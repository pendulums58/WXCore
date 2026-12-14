#include "value.h"

#include <algorithm>
#include <array>
#include <cctype>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <functional>
#include <iterator>
#include <map>
#include <tuple>
#include <sstream>
#include <vector>

#include "../ai/src/ai_model.h"
#include "ai_match.h"
#include "card_db.h"
#include "fuzz.h"
#include "job.h"
#include "parallel.h"
#include "wx_ai.h"

namespace wxvalue {

namespace {

// 덱 풀: 덱 목록 파일(학습 앱) > 접두어 > 구축덱(pool이 비면, 시험 덱 제외)
std::vector<std::string> pool_of(const Options& opt) {
  return opt.deck_list.empty() ? wxaimatch::deck_pool(opt.pool, opt.pool.empty()) : wxaimatch::deck_list(opt.deck_list);
}

// 판 n개를 묶음(스레드 수 × 4)으로 나눠 play(i, 결과)를 여러 스레드로 부르고, 묶음마다 apply(i, 결과)를 i 순서대로 부른다.
// play는 공유 상태를 바꾸지 않는다. 합치는 순서가 늘 같아 스레드 수와 상관없이 같은 결과(--threads)
template <class R, class Play, class Apply>
void in_batches(int n, Play play, Apply apply) {
  const int batch = std::max(1, wxpar::threads() * 4);
  for (int b = 0; b < n; b += batch) {
    const int k = std::min(batch, n - b);
    std::vector<R> res(static_cast<size_t>(k));
    wxpar::run(k, [&](int j) { play(b + j, res[static_cast<size_t>(j)]); });
    for (int j = 0; j < k; ++j) apply(b + j, res[static_cast<size_t>(j)]);
  }
}

// 학습 앱(--progress-json): 이번 실행의 판 수와 남은 시간
void emit_progress(const char* stage, int done, int total, std::chrono::steady_clock::time_point started) {
  if (!wxjob::enabled()) return;
  const double elapsed = std::chrono::duration<double>(std::chrono::steady_clock::now() - started).count();
  wxjob::emit(wxjob::Out("progress").str("stage", stage).num("done", done).num("total", total)
                  .num("eta", done > 0 ? elapsed / done * (total - done) : -1));
}

struct State {
  std::vector<float> x;
  int turn = 0;
  bool acted = false;  // 이 상태에서 행동(SELECT_ACTION)을 골랐다
  uint8_t kind = 0;
  uint32_t cid = 0;
};

struct Sample {
  std::vector<float> x;
  float z;  // 그 자리가 이겼나
  int turn;
};

struct Model {
  std::vector<double> w;
  std::vector<int> fix;  // 특징마다 0 = 자유, 2 = 0으로 고정, 1 = 0 이상, -1 = 0 이하(--drop·--nonneg·--nonpos)
  double b = 0;
  long long games = 0;
  wxai_impl::TreeModel tree;  // 트리 V(3-4c, value_tree.json). 있으면 선형 대신 쓴다
  void clamp() {
    for (size_t i = 0; i < w.size() && i < fix.size(); ++i)
      if (fix[i] == 2 || (fix[i] == 1 && w[i] < 0) || (fix[i] == -1 && w[i] > 0)) w[i] = 0;
  }
  double v(const std::vector<float>& x) const {
    if (!tree.empty()) return x.size() == tree.dim() ? std::clamp(tree.predict(x.data()), 0.0, 1.0) : 0.5;
    double s = b;
    for (size_t i = 0; i < w.size() && i < x.size(); ++i) s += w[i] * x[i];
    return 1 / (1 + std::exp(-s));
  }
};

uint64_t mix(uint64_t z) {
  z += 0x9E3779B97F4A7C15ull;
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
  return z ^ (z >> 31);
}

// 셀프 플레이 한 판(V 학습·카드 점수표)
struct Game {
  bool ok = false;
  std::vector<State> st[2];
  int winner = 0;
};

// 한 판(AI 대 AI)을 두고 자리마다 판 특징 순서와 승패. 실패하면 false
bool play_game(uint64_t seed, const std::vector<std::string>& pool, std::vector<State> states[2], int& winner,
               std::string* decks = nullptr) {
  const uint64_t h = mix(seed);
  const std::string& d0 = pool[h % pool.size()];
  const std::string& d1 = pool[(h >> 32) % pool.size()];
  if (decks) decks[0] = d0, decks[1] = d1;
  const size_t n = wxai_features(nullptr, nullptr, 0);
  std::function<void(int, wxai*)> rec = [&](int seat, wxai* ai) {
    State s;
    s.x.resize(n);
    wxai_features(ai, s.x.data(), n);
    s.turn = static_cast<int>(std::lround(s.x[21] * 20));  // 특징 21 = 턴/20
    // 직전 결정에서 고른 행동(이 자리는 결정마다 여기를 지나므로, 아직 안 읽은 행동은 바로 앞 상태의 것)
    uint8_t kind = 0;
    uint32_t cid = 0;
    if (wxai_take_action(ai, &kind, &cid) && !states[seat].empty()) {
      State& prev = states[seat].back();
      prev.acted = true;
      prev.kind = kind;
      prev.cid = cid;
    }
    states[seat].push_back(std::move(s));
  };
  wxaimatch::Summary sum;
  std::string why;
  if (!wxaimatch::play(seed, d0, d1, true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, &rec)) return false;
  winner = sum.ai_wins ? 0 : 1;  // AI 대 AI: ai_wins는 0번 자리가 이긴 판
  return true;
}

// TD(λ): 한 자리의 상태 순서와 최종 승패로 λ-수익을 거꾸로 만들고, 그쪽으로 V를 당긴다(로지스틱: 기울기 = (목표 − V)·x)
void td_update(Model& m, const std::vector<State>& seq, double z, double lambda, double alpha) {
  if (seq.empty()) return;
  std::vector<double> v(seq.size());
  for (size_t t = 0; t < seq.size(); ++t) v[t] = m.v(seq[t].x);
  std::vector<double> g(seq.size());
  double next = z;  // 마지막 상태의 목표는 최종 승패
  for (size_t t = seq.size(); t-- > 0;) {
    g[t] = next;
    next = (1 - lambda) * v[t] + lambda * g[t];
  }
  const double step = alpha / seq.size();
  for (size_t t = 0; t < seq.size(); ++t) {
    const double e = g[t] - v[t];
    m.b += step * e;
    for (size_t i = 0; i < m.w.size(); ++i) m.w[i] += step * e * seq[t].x[i];
  }
  m.clamp();
}

using wxtest::read_file;

// 카드 점수표: (cid, 행동 종류, 상황) → [횟수, V 상승 합]. 상황 = 턴 구간 × 내 턴(Brain::situation과 같게)
using Cells = std::map<std::tuple<uint32_t, uint32_t, uint32_t>, std::pair<double, double>>;
// 연계 칸(A5f): (직전 cid, 직전 종류, cid, 종류) → [횟수, 나머지 이득 합]. 파일에는 cells 안에 "x…" 키로
using Combos = std::map<std::tuple<uint32_t, uint32_t, uint32_t, uint32_t>, std::pair<double, double>>;

uint32_t situation(int turn, bool my_turn) { return (turn <= 4 ? 0 : turn <= 8 ? 1 : 2) * 2 + (my_turn ? 1 : 0); }

// 행동의 가치 = 다음 행동을 고를 때(효과가 다 처리된 뒤)의 V − 고를 때의 V. 마지막 행동은 최종 승패까지
void add_cells(const Model& m, const std::vector<State>& seq, double z, Cells& cells) {
  for (size_t i = 0; i < seq.size(); ++i) {
    if (!seq[i].acted || !seq[i].cid || seq[i].kind == 0) continue;
    size_t j = i + 1;
    while (j < seq.size() && !seq[j].acted) ++j;
    const double after = j < seq.size() ? m.v(seq[j].x) : z;
    auto& c = cells[{seq[i].cid, seq[i].kind, situation(seq[i].turn, seq[i].x[22] > 0.5f)}];
    c.first += 1;
    c.second += after - m.v(seq[i].x);
  }
}

void load_cells(Cells& cells, long long& games, const std::string& text, Combos* combos = nullptr) {
  if (size_t k = text.find("\"games\""); k != std::string::npos)
    games = static_cast<long long>(std::strtod(text.c_str() + text.find(':', k) + 1, nullptr));
  size_t pos = text.find("\"cells\"");
  if (pos == std::string::npos) return;
  pos += 6;
  for (;;) {
    const size_t q = text.find('"', pos + 1);
    if (q == std::string::npos) break;
    const size_t q2 = text.find('"', q + 1);
    const size_t br = text.find('[', q2);
    if (q2 == std::string::npos || br == std::string::npos) break;
    char* end = nullptr;
    if (text[q + 1] == 'x') {
      uint32_t v[4] = {};
      const char* k = text.c_str() + q + 2;
      for (auto& x : v) {
        x = static_cast<uint32_t>(std::strtoul(k, &end, 10));
        k = *end == '.' ? end + 1 : end;
      }
      const double n = std::strtod(text.c_str() + br + 1, &end);
      const double sum = std::strtod(end + 1, &end);
      if (combos) (*combos)[{v[0], v[1], v[2], v[3]}] = {n, sum};
      pos = text.find(']', br);
      continue;
    }
    const uint32_t cid = static_cast<uint32_t>(std::strtoul(text.c_str() + q + 1, &end, 10));
    const uint32_t kind = static_cast<uint32_t>(std::strtoul(end + 1, &end, 10));
    const uint32_t sit = static_cast<uint32_t>(std::strtoul(end + 1, &end, 10));
    const double n = std::strtod(text.c_str() + br + 1, &end);
    const double sum = std::strtod(end + 1, &end);
    cells[{cid, kind, sit}] = {n, sum};
    pos = text.find(']', br);
  }
}

struct Metrics {
  double logloss = 0, acc = 0;
  double acc_stage[3] = {};  // 턴 1~4, 5~8, 9~
  long long n = 0, n_stage[3] = {};
};

Metrics evaluate(const Model& m, const std::vector<Sample>& data) {
  Metrics r;
  long long right_stage[3] = {};
  for (const Sample& s : data) {
    const double p = std::clamp(m.v(s.x), 1e-6, 1 - 1e-6);
    r.logloss -= s.z * std::log(p) + (1 - s.z) * std::log(1 - p);
    const bool right = (p >= 0.5) == (s.z >= 0.5);
    r.acc += right;
    const int st = s.turn <= 4 ? 0 : s.turn <= 8 ? 1 : 2;
    ++r.n_stage[st];
    right_stage[st] += right;
    ++r.n;
  }
  if (r.n) {
    r.logloss /= r.n;
    r.acc /= r.n;
  }
  for (int i = 0; i < 3; ++i) r.acc_stage[i] = r.n_stage[i] ? static_cast<double>(right_stage[i]) / r.n_stage[i] : 0;
  return r;
}

// value.json: {"games": N, "bias": b, "weights": {"이름": 값, ...}}(이름 순서는 wxai_feature_name)
void load(Model& m, const std::string& text) {
  auto num_after = [&](const std::string& key, double& v) {
    const size_t k = text.find("\"" + key + "\"");
    if (k == std::string::npos) return false;
    const size_t c = text.find(':', k);
    if (c == std::string::npos) return false;
    v = std::strtod(text.c_str() + c + 1, nullptr);
    return true;
  };
  double v = 0;
  if (text.find("\"wx-gbdt-1\"") != std::string::npos) {  // 트리 V: 특징 이름이 지금과 같아야 쓴다
    m.games = 0;
    if (!m.tree.load(text) || m.tree.dim() != m.w.size()) {
      m.tree = {};
      return;
    }
    for (size_t i = 0; i < m.w.size(); ++i)
      if (m.tree.names()[i] != wxai_feature_name(i)) {
        std::printf("트리 V의 특징 %zu(%s)가 지금(%s)과 다름: 쓰지 않음\n", i, m.tree.names()[i].c_str(), wxai_feature_name(i));
        m.tree = {};
        return;
      }
    if (num_after("games", v)) m.games = static_cast<long long>(v);
    return;
  }
  if (num_after("games", v)) m.games = static_cast<long long>(v);
  if (num_after("bias", v)) m.b = v;
  for (size_t i = 0; i < m.w.size(); ++i)
    if (num_after(wxai_feature_name(i), v)) m.w[i] = v;
}

void save(const Model& m, const std::string& path, double lambda) {
  std::ostringstream s;
  s << "{\n  \"note\": \"판 평가 함수 V = σ(bias + Σ 가중치·특징). wx_runner --learn-value(TD(λ))\",\n  \"games\": " << m.games
    << ",\n  \"lambda\": " << lambda << ",\n  \"bias\": " << m.b << ",\n  \"weights\": {";
  for (size_t i = 0; i < m.w.size(); ++i) s << (i ? ",\n    " : "\n    ") << "\"" << wxai_feature_name(i) << "\": " << m.w[i];
  s << "\n  }\n}\n";
  std::ofstream f(path, std::ios::binary);
  f << s.str();
}

}  // namespace

int run_cards(const Options& opt) {
  const std::string vpath = opt.value.empty() ? wxtest::data_dir() + "/ai/data/value.json" : opt.value;
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/card_values_td.json" : opt.out;
  const std::string rep = opt.report.empty() ? wxtest::data_dir() + "/ai/reports/card_values.md" : opt.report;
  const std::vector<std::string> pool = pool_of(opt);
  if (pool.empty()) {
    std::printf("FAIL cards: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  Model m;
  m.w.assign(wxai_features(nullptr, nullptr, 0), 0.0);
  load(m, read_file(vpath));
  if (m.games == 0) {
    std::printf("FAIL cards: 판 평가 함수가 없음(먼저 --learn-value)\n");
    return 0;
  }
  Cells cells;
  long long games = 0;
  load_cells(cells, games, read_file(out));
  int trained = 0, failed = 0;
  in_batches<Game>(
      opt.games, [&](int g, Game& r) { r.ok = play_game(mix(opt.seed * 15485863 + games + g), pool, r.st, r.winner); },
      [&](int g, Game& r) {
        if (!r.ok) {
          ++failed;
          return;
        }
        for (int p = 0; p < 2; ++p) add_cells(m, r.st[p], p == r.winner ? 1.0 : 0.0, cells);
        ++trained;
        if ((g + 1) % 500 == 0) {
          std::printf("  %d판: 칸 %zu개\n", g + 1, cells.size());
          std::fflush(stdout);
        }
      });
  games += trained;
  constexpr double kShrink = 30;  // Brain 기본값과 같게
  {
    std::ostringstream s;
    s << "{\n  \"note\": \"카드 점수표: cid.행동 종류.상황 → [횟수, V 상승 합]. 상황 = 턴 구간(1~4, 5~8, 9~)×2 + 내 턴. wx_runner --learn-cards\",\n"
      << "  \"games\": " << games << ",\n  \"shrink\": " << kShrink << ",\n  \"cells\": {";
    bool first = true;
    for (const auto& [k, v] : cells) {
      s << (first ? "\n    " : ",\n    ") << "\"" << std::get<0>(k) << "." << std::get<1>(k) << "." << std::get<2>(k) << "\": [" << v.first
        << ", " << v.second << "]";
      first = false;
    }
    s << "\n  }\n}\n";  // cells는 끝에(읽는 쪽이 cells 뒤를 칸으로 읽는다)
    std::ofstream f(out, std::ios::binary);
    f << s.str();
  }
  // 보고서: 같은 종류·상황 평균 대비, 축소 보정한 값이 큰/작은 칸
  std::map<std::pair<uint32_t, uint32_t>, std::pair<double, double>> base;
  for (const auto& [k, v] : cells) {
    auto& b = base[{std::get<1>(k), std::get<2>(k)}];
    b.first += v.first;
    b.second += v.second;
  }
  struct Row {
    double rel;
    uint32_t cid, kind, sit;
    double n, mean;
  };
  std::vector<Row> rows;
  for (const auto& [k, v] : cells) {
    const auto& b = base[{std::get<1>(k), std::get<2>(k)}];
    const double bm = b.second / b.first;
    rows.push_back({(v.second - v.first * bm) / (v.first + kShrink), std::get<0>(k), std::get<1>(k), std::get<2>(k), v.first,
                    v.second / v.first});
  }
  std::sort(rows.begin(), rows.end(), [](const Row& a, const Row& b) { return a.rel > b.rel; });
  static const char* kKinds[] = {"끝", "시그니", "치움", "사용", "【起】", "그로우", "키", "레조나"};
  static const char* kSits[] = {"초반·상대 턴", "초반·내 턴", "중반·상대 턴", "중반·내 턴", "후반·상대 턴", "후반·내 턴"};
  std::ofstream r(rep, std::ios::binary);
  r << "# 카드 점수표\n\n- 셀프 플레이(덱 풀 `" << (opt.pool.empty() ? "구축덱" : opt.pool + "*") << "` " << pool.size() << "개) 누적 " << games
    << "판, 칸 " << cells.size() << "개, 실패 " << failed << "판\n"
    << "- 값 = 그 행동 뒤 V 상승 − 같은 종류·상황 평균(횟수 " << kShrink << "만큼 0 쪽으로 당김). AI 점수에는 가중치 `card_value`를 곱해 더한다\n\n";
  auto table = [&](const char* title, auto begin, auto end) {
    r << "## " << title << "\n\n| 카드 | 행동 | 상황 | 횟수 | V 상승 평균 | 값 |\n| --- | --- | --- | --- | --- | --- |\n";
    int k = 0;
    for (auto it = begin; it != end && k < 30; ++it, ++k) {
      char line[512];
      std::snprintf(line, sizeof line, "| %s | %s | %s | %.0f | %+.4f | %+.4f |\n", wxfuzz::real_db().name_of(it->cid).c_str(),
                    it->kind < 8 ? kKinds[it->kind] : "?", it->sit < 6 ? kSits[it->sit] : "?", it->n, it->mean, it->rel);
      r << line;
    }
    r << "\n";
  };
  table("좋은 행동(위 30)", rows.begin(), rows.end());
  table("나쁜 행동(아래 30)", rows.rbegin(), rows.rend());
  std::printf("카드 점수표: %d판 학습(누적 %lld판), 칸 %zu개 → %s\n", trained, games, cells.size(), out.c_str());
  return trained;
}

namespace {

void save_cells(const Cells& cells, long long games, double shrink, const std::string& path, const char* note,
                const Combos* combos = nullptr, bool end_baseline = false) {
  std::ostringstream s;
  s << "{\n  \"note\": \"" << note << "\",\n  \"games\": " << games << ",\n  \"shrink\": " << shrink << ",\n";
  // 행동 칸이 「끝내기 갈래 대비 이득」인 표(--vs-end). AI는 같은 종류 평균을 빼지 않고 그대로 쓴다
  if (end_baseline) s << "  \"baseline\": \"end\",\n";
  s << "  \"cells\": {";
  bool first = true;
  for (const auto& [k, v] : cells) {
    s << (first ? "\n    " : ",\n    ") << "\"" << std::get<0>(k) << "." << std::get<1>(k) << "." << std::get<2>(k) << "\": [" << v.first
      << ", " << v.second << "]";
    first = false;
  }
  if (combos)
    for (const auto& [k, v] : *combos)
      s << ",\n    \"x" << std::get<0>(k) << "." << std::get<1>(k) << "." << std::get<2>(k) << "." << std::get<3>(k) << "\": [" << v.first
        << ", " << v.second << "]";
  s << "\n  }\n}\n";  // cells는 끝에(읽는 쪽이 cells 뒤를 칸으로 읽는다)
  std::ofstream f(path, std::ios::binary);
  f << s.str();
}

const char* hint_name(uint32_t h);

// 행동 종류(0~7) 또는 카드 고르기 칸 종류(32 + 힌트 = 내 카드, 96 + 힌트 = 상대 카드, A5i. 행동 태그를 알면 128/192 + 태그)
std::string kind_name(uint32_t k) {
  static const char* kKinds[] = {"끝", "시그니", "치움", "사용", "【起】", "그로우", "키", "레조나"};
  if (k < 8) return kKinds[k];
  if (k >= 128 && k < 256) return std::string(k >= 192 ? "상대 카드 고르기(" : "내 카드 고르기(") + wxai_tag_name(static_cast<int>(k & 63)) + ")";
  if (k >= 32 && k < 128) {
    const uint32_t h = k >= 96 ? k - 96 : k - 32;
    const char* hn = hint_name(h);
    return std::string(k >= 96 ? "상대 카드 고르기(" : "내 카드 고르기(") + (hn ? hn : "힌트 " + std::to_string(h)) + ")";
  }
  return "?";
}

const char* hint_name(uint32_t h) {
  switch (h) {
    case WX_HINT_MAIN: return "메인";
    case WX_HINT_ATTACK_SIGNI: return "시그니 어택";
    case WX_HINT_ATTACK_LRIG: return "루리그 어택";
    case WX_HINT_ENA_CHARGE: return "에나 차지";
    case WX_HINT_DISCARD: return "버리기";
    case WX_HINT_RULE_TRASH: return "룰 트래시";
    case WX_HINT_TARGET: return "대상";
    case WX_HINT_SELECT: return "고르기";
    case WX_HINT_EXCEED: return "엑시드";
    case WX_HINT_RESONA: return "레조나 재료";
    case WX_HINT_REMOVE: return "리무브";
    case WX_HINT_LIFEBURST: return "라이프 버스트";
    case WX_HINT_NONE: return "힌트 없음";
    default: return nullptr;
  }
}

// 고르기 모델 회귀 합계(A5k): 종류(32 + 힌트 등)마다 [지점 안에서 가운데로 맞춘] 특징 x와 이득 y의 XᵀX·Xᵀy·yᵀy·횟수
struct PickStat {
  double n = 0, yy = 0;
  std::vector<double> xx, xy;
};
using PickStats = std::map<uint32_t, PickStat>;

size_t pick_dim() { return wxai_pick_features(nullptr, 0, nullptr, 0); }

void pick_add(PickStats& ps, uint32_t kind, const std::vector<double>& x, double y) {
  const size_t F = x.size();
  PickStat& s = ps[kind];
  if (s.xx.empty()) {
    s.xx.assign(F * F, 0);
    s.xy.assign(F, 0);
  }
  s.n += 1;
  s.yy += y * y;
  for (size_t i = 0; i < F; ++i) {
    s.xy[i] += x[i] * y;
    for (size_t j = 0; j < F; ++j) s.xx[i * F + j] += x[i] * x[j];
  }
}

// {"features": F, "kinds": {"종류": {"n": n, "yy": s, "xy": [...], "xx": [...]}, ...}}. 특징 수가 다르면 읽지 않는다
bool load_pick_stats(PickStats& ps, const std::string& json) {
  const size_t F = pick_dim();
  const size_t fk = json.find("\"features\"");
  if (fk == std::string::npos || std::strtoul(json.c_str() + json.find(':', fk) + 1, nullptr, 10) != F) return false;
  auto read_arr = [&](size_t from, const char* key, std::vector<double>& v, size_t count) {
    size_t p = json.find(key, from);
    p = json.find('[', p);
    const char* c = json.c_str() + p + 1;
    char* end = nullptr;
    v.assign(count, 0);
    for (size_t i = 0; i < count; ++i) {
      v[i] = std::strtod(c, &end);
      c = end;
      while (*c == ',' || *c == ' ' || *c == '\n') ++c;
    }
  };
  for (size_t q = json.find("\"k", json.find("\"kinds\"") + 7); q != std::string::npos; q = json.find("\"k", q + 1)) {
    const uint32_t kind = static_cast<uint32_t>(std::strtoul(json.c_str() + q + 2, nullptr, 10));
    PickStat add;
    const size_t nk = json.find("\"n\"", q);
    add.n = std::strtod(json.c_str() + json.find(':', nk) + 1, nullptr);
    const size_t yk = json.find("\"yy\"", q);
    add.yy = std::strtod(json.c_str() + json.find(':', yk) + 1, nullptr);
    read_arr(q, "\"xy\"", add.xy, F);
    read_arr(q, "\"xx\"", add.xx, F * F);
    PickStat& s = ps[kind];
    if (s.xx.empty()) {
      s.xx.assign(F * F, 0);
      s.xy.assign(F, 0);
    }
    s.n += add.n;
    s.yy += add.yy;
    for (size_t i = 0; i < F; ++i) s.xy[i] += add.xy[i];
    for (size_t i = 0; i < F * F; ++i) s.xx[i] += add.xx[i];
  }
  return true;
}

void save_pick_stats(const PickStats& ps, const std::string& path) {
  std::ofstream f(path, std::ios::binary);
  f << "{\n  \"note\": \"고르기 모델 회귀 합계(종류마다 지점 안에서 가운데로 맞춘 특징 x와 이득 y). wx_runner --branch --picks --pick-stats, 풀기는 --fit-picks\",\n";
  f << "  \"features\": " << pick_dim() << ",\n  \"kinds\": {";
  bool first = true;
  char buf[64];
  for (const auto& [k, s] : ps) {
    std::snprintf(buf, sizeof buf, "%.10g", s.n);
    f << (first ? "" : ",") << "\n    \"k" << k << "\": {\"n\": " << buf;
    std::snprintf(buf, sizeof buf, "%.10g", s.yy);
    f << ", \"yy\": " << buf << ", \"xy\": [";
    for (size_t i = 0; i < s.xy.size(); ++i) {
      std::snprintf(buf, sizeof buf, "%s%.10g", i ? ", " : "", s.xy[i]);
      f << buf;
    }
    f << "], \"xx\": [";
    for (size_t i = 0; i < s.xx.size(); ++i) {
      std::snprintf(buf, sizeof buf, "%s%.10g", i ? ", " : "", s.xx[i]);
      f << buf;
    }
    f << "]}";
    first = false;
  }
  f << "\n  }\n}\n";
}

// (A + λI) w = b. 가우스 소거(부분 피벗)
std::vector<double> ridge_solve(std::vector<double> a, std::vector<double> b, double lambda) {
  const size_t F = b.size();
  for (size_t i = 0; i < F; ++i) a[i * F + i] += lambda;
  for (size_t c = 0; c < F; ++c) {
    size_t piv = c;
    for (size_t r = c + 1; r < F; ++r)
      if (std::fabs(a[r * F + c]) > std::fabs(a[piv * F + c])) piv = r;
    if (std::fabs(a[piv * F + c]) < 1e-12) continue;
    if (piv != c) {
      for (size_t j = 0; j < F; ++j) std::swap(a[c * F + j], a[piv * F + j]);
      std::swap(b[c], b[piv]);
    }
    for (size_t r = 0; r < F; ++r) {
      if (r == c) continue;
      const double m = a[r * F + c] / a[c * F + c];
      if (m == 0) continue;
      for (size_t j = c; j < F; ++j) a[r * F + j] -= m * a[c * F + j];
      b[r] -= m * b[c];
    }
  }
  std::vector<double> w(F, 0);
  for (size_t i = 0; i < F; ++i)
    if (std::fabs(a[i * F + i]) >= 1e-12) w[i] = b[i] / a[i * F + i];
  return w;
}

// 합계로 본 잔차 제곱합: yy − 2wᵀXᵀy + wᵀXᵀXw
double pick_sse(const PickStat& s, const std::vector<double>& w) {
  const size_t F = w.size();
  double e = s.yy;
  for (size_t i = 0; i < F; ++i) {
    e -= 2 * w[i] * s.xy[i];
    for (size_t j = 0; j < F; ++j) e += w[i] * s.xx[i * F + j] * w[j];
  }
  return e;
}

// 행동 이득 모델 기록(ai-design 3-6). 머리: "WXS1", u32 판 특징 수, u32 선택지 특징 수, u32 이름 바이트 수, 이름들(판 → 선택지, 줄마다 하나).
// 줄: u64 묶음(판 시드: 같은 지점의 후보끼리 같다), u8 AI가 고른 후보인가, f32 이득(그 후보 V − 후보 평균), f32 판 특징, f32 선택지 특징
class SampleWriter {
 public:
  // board_only: 선택지 특징 없이 판 특징만(V 상태 기록, 3-4c)
  bool open(const std::string& path, std::string& why, bool board_only = false) {
    const size_t nx = wxai_features(nullptr, nullptr, 0), no = board_only ? 0 : wxai_option_features(nullptr, 0, nullptr, 0);
    std::string names;
    for (size_t i = 0; i < nx; ++i) names += std::string(wxai_feature_name(i)) + "\n";
    for (size_t i = 0; i < no; ++i) names += std::string(wxai_option_feature_name(i)) + "\n";
    std::string head = "WXS1";
    auto u32 = [&](uint32_t v) { head.append(reinterpret_cast<const char*>(&v), 4); };
    u32(static_cast<uint32_t>(nx));
    u32(static_cast<uint32_t>(no));
    u32(static_cast<uint32_t>(names.size()));
    head += names;
    std::error_code ec;
    const uintmax_t size = std::filesystem::exists(path, ec) ? std::filesystem::file_size(path, ec) : 0;
    std::string old_head(static_cast<size_t>(std::min<uintmax_t>(size, head.size())), '\0');
    if (size) std::ifstream(path, std::ios::binary).read(old_head.data(), static_cast<std::streamsize>(old_head.size()));
    if (size && old_head != head) {
      why = path + "의 머리(특징 수·이름)가 지금과 다름";
      return false;
    }
    if (std::filesystem::path(path).has_parent_path()) std::filesystem::create_directories(std::filesystem::path(path).parent_path());
    // 중간에 멈춘 실행이 남긴 잘린 줄은 잘라 낸다(그대로 이어 쓰면 뒤 줄이 전부 밀린다)
    const size_t row_size = 8 + 1 + 4 + 4 * (nx + no);
    if (size && (size - head.size()) % row_size != 0) {
      std::filesystem::resize_file(path, size - (size - head.size()) % row_size, ec);
      if (ec) {
        why = path + "의 잘린 줄을 잘라 낼 수 없음";
        return false;
      }
    }
    f_.open(path, std::ios::binary | std::ios::app);
    if (!f_) {
      why = path + "를 열 수 없음";
      return false;
    }
    if (!size) f_.write(head.data(), static_cast<std::streamsize>(head.size()));
    nx_ = nx;
    no_ = no;
    return true;
  }
  bool is_open() const { return f_.is_open(); }
  size_t option_dim() const { return no_; }
  void row(uint64_t group, bool chosen, float y, const std::vector<float>& x, const float* o) {
    if (x.size() != nx_) return;
    const uint8_t c = chosen ? 1 : 0;
    f_.write(reinterpret_cast<const char*>(&group), 8);
    f_.write(reinterpret_cast<const char*>(&c), 1);
    f_.write(reinterpret_cast<const char*>(&y), 4);
    f_.write(reinterpret_cast<const char*>(x.data()), static_cast<std::streamsize>(4 * nx_));
    if (no_) f_.write(reinterpret_cast<const char*>(o), static_cast<std::streamsize>(4 * no_));
    ++rows_;
  }
  void flush() { f_.flush(); }
  long long rows() const { return rows_; }

 private:
  std::ofstream f_;
  size_t nx_ = 0, no_ = 0;
  long long rows_ = 0;
};

}  // namespace

int run_branch(const Options& opt) {
  const std::string vpath = opt.value.empty() ? wxtest::data_dir() + "/ai/data/value.json" : opt.value;
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/card_values.json" : opt.out;
  const std::string rep =
      opt.report.empty() ? wxtest::data_dir() + (opt.picks && !opt.both ? "/ai/reports/branch_picks.md" : "/ai/reports/branch.md") : opt.report;
  const std::vector<std::string> pool = pool_of(opt);
  if (pool.empty()) {
    std::printf("FAIL branch: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  Model m;
  m.w.assign(wxai_features(nullptr, nullptr, 0), 0.0);
  load(m, read_file(vpath));
  if (m.games == 0) {
    std::printf("FAIL branch: 판 평가 함수가 없음(먼저 --learn-value)\n");
    return 0;
  }
  Cells cells;
  Combos combos;
  long long games = 0;
  const std::string old = read_file(out);
  load_cells(cells, games, old, &combos);
  // 고르기 모델 합계(A5k)
  PickStats pstats;
  const bool want_pstats = (opt.picks || opt.both) && !opt.pick_stats.empty();
  if (want_pstats) {
    const std::string ps_old = read_file(opt.pick_stats);
    if (!ps_old.empty() && !load_pick_stats(pstats, ps_old)) {
      std::printf("FAIL branch: %s의 고르기 특징 수가 지금(%zu)과 다름\n", opt.pick_stats.c_str(), pick_dim());
      return 0;
    }
  }
  SampleWriter samples;
  if (!opt.samples.empty()) {
    std::string why;
    if (!samples.open(opt.samples, why)) {
      std::printf("FAIL branch: %s\n", why.c_str());
      return 0;
    }
  }
  // 끝내기 기준 표: --vs-end로 시작했거나 이미 그런 표에 이어 모은다(카드 고르기는 늘 후보 평균 기준이라 섞여도 된다)
  const bool end_table = opt.vs_end || old.find("\"baseline\": \"end\"") != std::string::npos;
  const bool use_end = opt.vs_end && (opt.both || !opt.picks);  // 카드 고르기 판에는 쓰지 않는다
  // 시작할 때의 카드 점수(Brain과 같은 계산): 연계 칸에는 이것이 설명하지 못한 나머지만 모은다
  std::map<std::tuple<uint32_t, uint32_t, uint32_t>, double> cv;
  {
    std::map<std::pair<uint32_t, uint32_t>, std::pair<double, double>> base;
    for (const auto& [k, v] : cells) {
      auto& b = base[{std::get<1>(k), std::get<2>(k)}];
      b.first += v.first;
      b.second += v.second;
    }
    for (const auto& [k, v] : cells) {
      const auto& b = base[{std::get<1>(k), std::get<2>(k)}];
      cv[k] = (v.second - v.first * b.second / b.first) / (v.first + 30);
    }
  }
  constexpr size_t kMaxAlts = 6;  // 후보가 많으면 고른 것 + 무작위 5개
  constexpr double kShrink = 30;
  const char* kNote = "갈라 보기 카드 점수표: cid.행동 종류.상황 → [횟수, 이득 합(그 후보 V − 후보 평균)]. wx_runner --branch";
  // 결정 종류(요청 힌트 × 고른 행동 종류)별 후회 합·횟수
  std::map<std::pair<uint32_t, uint32_t>, std::pair<double, int>> regret;
  int trained = 0, failed = 0, points_seen = 0, branches = 0, rejected = 0, flat = 0;
  const auto started = std::chrono::steady_clock::now();
  // 판 하나의 계산(대전·갈래). 공유 상태(V·카드 점수)는 읽기만 한다. 표에 더하기는 아래 apply가 판 순서대로
  struct Res {
    bool failed = false, point = false, flat = false, picks = false;
    int branches = 0, rejected = 0;
    uint64_t seed = 0;
    wxaimatch::Branch::Point pt;
    std::vector<std::pair<uint32_t, double>> q;
    uint32_t chosen_opt = 0, end_opt = 0, prev_cid = 0, prev_kind = 0;
  };
  auto compute = [&](int g, Res& res) {
    const uint64_t seed = mix(opt.seed * 2147483647ull + games + g);
    res.seed = seed;
    const uint64_t h = mix(seed);
    const std::string& d0 = pool[h % pool.size()];
    const std::string& d1 = pool[(h >> 32) % pool.size()];
    // 이 판이 갈라 볼 쪽(--both면 판마다 시드로)
    const bool picks = opt.both ? ((h >> 17) & 1) != 0 : opt.picks;
    const bool end_base = use_end && !picks;
    res.picks = picks;
    if (std::getenv("WX_BRANCH_DEBUG")) {
      std::printf("  판 %d: 시드 %llu, %s 대 %s\n", g, static_cast<unsigned long long>(seed), d0.c_str(), d1.c_str());
      std::fflush(stdout);
    }
    std::vector<wxaimatch::Branch::Point> pts;
    wxaimatch::Branch base;
    base.points = &pts;
    base.picks = picks;
    wxaimatch::Summary sum;
    std::string why;
    if (!wxaimatch::play(seed, d0, d1, true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &base)) {
      res.failed = true;
      return;
    }
    std::vector<size_t> cand;
    for (size_t i = 0; i < pts.size(); ++i) {
      const auto& p = pts[i];
      // --picks: AI가 고르지 않은 배우는 카드가 있는 카드 고르기만. 아니면 후보 2개 이상의 행동 선택만
      if (!picks ? p.type == WX_REQ_SELECT_ACTION && p.kinds.size() >= 2
                     : p.type == WX_REQ_SELECT_CARDS && !p.answer.empty() && p.answer.size() < p.handles.size())
        // --vs-end: 끝내기(안 하기) 선택지가 있는 지점만
        if (!end_base || std::find(p.kinds.begin(), p.kinds.end(), static_cast<uint8_t>(WX_ACT_END)) != p.kinds.end())
          cand.push_back(i);
    }
    if (cand.empty()) return;
    uint64_t r = mix(h ^ 0x5bd1e995);
    const size_t pi = cand[r % cand.size()];
    const auto& pt = pts[pi];
    // 같은 턴에 같은 자리가 마지막으로 고른 행동(끝 제외). Brain의 「직전 행동」과 같다
    for (size_t j = pi; !picks && j-- > 0 && pts[j].turn == pt.turn;) {
      const auto& pj = pts[j];
      if (pj.type != WX_REQ_SELECT_ACTION || pj.seat != pt.seat || pj.chosen >= pj.kinds.size() || pj.kinds[pj.chosen] == WX_ACT_END || !pj.cids[pj.chosen]) continue;
      res.prev_cid = pj.cids[pj.chosen];
      res.prev_kind = pj.kinds[pj.chosen];
      break;
    }
    res.point = true;
    // 갈라 볼 후보: 고른 것 + 나머지(많으면 무작위로). 카드 고르기는 AI가 고른 카드 중 하나(swap_out)를 고르지 않은 카드로 바꾼 답
    std::vector<uint32_t> alts;
    size_t swap_out = 0;
    if (picks) {
      r = mix(r);
      swap_out = r % pt.answer.size();
    }
    const uint32_t chosen_opt = !picks ? pt.chosen
                                           : static_cast<uint32_t>(std::find(pt.handles.begin(), pt.handles.end(), pt.answer[swap_out]) -
                                                                   pt.handles.begin());
    for (uint32_t i = 0; i < pt.kinds.size(); ++i) {
      if (i == chosen_opt) continue;
      if (picks && (!pt.kinds[i] || std::find(pt.answer.begin(), pt.answer.end(), pt.handles[i]) != pt.answer.end())) continue;
      alts.push_back(i);
    }
    for (size_t i = alts.size(); i > 1; --i) {
      r = mix(r);
      std::swap(alts[i - 1], alts[r % i]);
    }
    if (alts.size() > kMaxAlts - 1) alts.resize(kMaxAlts - 1);
    alts.insert(alts.begin(), chosen_opt);
    // --vs-end: 끝내기 갈래는 늘 둔다(이득의 기준)
    const uint32_t end_opt = static_cast<uint32_t>(std::find(pt.kinds.begin(), pt.kinds.end(), static_cast<uint8_t>(WX_ACT_END)) - pt.kinds.begin());
    if (end_base && std::find(alts.begin(), alts.end(), end_opt) == alts.end()) {
      if (alts.size() >= kMaxAlts) alts.back() = end_opt;
      else alts.push_back(end_opt);
    }
    auto& q = res.q;
    for (uint32_t a : alts) {
      wxaimatch::Branch br;
      br.at = pt.index;
      br.pick = a;
      br.picks = picks;
      if (picks) {
        br.pick_answer = pt.answer;
        br.pick_answer[swap_out] = pt.handles[a];
      }
      br.horizon = opt.horizon;
      wxaimatch::Summary s2;
      std::string w2;
      ++res.branches;
      if (std::getenv("WX_BRANCH_DEBUG")) {
        std::printf("  갈래 %u(결정 %d)…\n", a, pt.index);
        std::fflush(stdout);
      }
      const bool ok = wxaimatch::play(seed, d0, d1, true, 0, w2, s2, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &br);
      if (br.rejected) {
        ++res.rejected;
        continue;
      }
      if (!ok && !br.stopped) continue;
      if (br.stopped) q.emplace_back(a, m.v(br.x));
      else if (br.ended) q.emplace_back(a, br.winner == pt.seat ? 1.0 : 0.0);
    }
    if (std::getenv("WX_BRANCH_DEBUG")) {  // 갈래 값 찍기(확인용)
      std::printf("  판 %d(%llu턴) 결정 %d(자리 %d, 턴 %d, 힌트 %u, 고름 %u):", g, static_cast<unsigned long long>(sum.turns), pt.index,
                  pt.seat, pt.turn, pt.hint, pt.chosen);
      for (const auto& [a, v] : q) std::printf(" %u(종류 %u)=%.4f", a, pt.kinds[a], v);
      std::printf("\n");
    }
    if (q.size() >= 2) {
      // 모든 갈래가 같으면(이미 진 판의 방어 창 등) 정보가 없다
      double lo = 2, hi = -1;
      for (const auto& e : q) {
        lo = std::min(lo, e.second);
        hi = std::max(hi, e.second);
      }
      res.flat = hi - lo < 1e-9;
    }
    res.pt = pt;
    res.chosen_opt = chosen_opt;
    res.end_opt = end_opt;
  };
  auto apply = [&](int g, Res& res) {
    emit_progress("갈라 보기", g + 1, opt.games, started);
    if (res.failed) {
      ++failed;
      return;
    }
    branches += res.branches;
    rejected += res.rejected;
    if (!res.point) return;
    ++points_seen;
    const auto& q = res.q;
    if (q.size() < 2) return;
    if (res.flat) {
      ++flat;
      return;
    }
    const auto& pt = res.pt;
    const uint32_t chosen_opt = res.chosen_opt, end_opt = res.end_opt, prev_cid = res.prev_cid, prev_kind = res.prev_kind;
    double mean = 0, best = -1, chosen_q = -1;
    for (const auto& [a, v] : q) {
      mean += v;
      best = std::max(best, v);
      if (a == chosen_opt) chosen_q = v;
    }
    mean /= q.size();
    if (use_end && !res.picks) {  // 기준 = 끝내기 갈래
      const auto e = std::find_if(q.begin(), q.end(), [&](const auto& x) { return x.first == end_opt; });
      if (e == q.end()) return;
      mean = e->second;
    }
    const uint32_t sit = situation(pt.turn, pt.x.size() > 22 && pt.x[22] > 0.5f);
    double mean_cv = 0;
    auto cv_of = [&](uint32_t a) {
      const auto it = cv.find({pt.cids[a], pt.kinds[a], sit});
      return it == cv.end() ? 0.0 : it->second;
    };
    for (const auto& e : q) mean_cv += cv_of(e.first);
    mean_cv /= q.size();
    if (want_pstats && res.picks && pt.pf.size() == pt.kinds.size() * pick_dim()) {
      // 특징·이득을 지점 안에서 가운데로(같은 답에서 카드 하나만 바꿨으므로 차이가 그 카드 몫)
      const size_t F = pick_dim();
      std::vector<double> mx(F, 0), x(F);
      for (const auto& e : q)
        for (size_t j = 0; j < F; ++j) mx[j] += pt.pf[e.first * F + j] / q.size();
      for (const auto& [a, v] : q) {
        if (pt.kinds[a] == 0) continue;
        for (size_t j = 0; j < F; ++j) x[j] = pt.pf[a * F + j] - mx[j];
        pick_add(pstats, pt.kinds[a], x, v - mean);
      }
    }
    if (samples.is_open() && pt.of.size() == pt.kinds.size() * samples.option_dim())
      for (const auto& [a, v] : q) samples.row(res.seed, a == chosen_opt, static_cast<float>(v - mean), pt.x, pt.of.data() + a * samples.option_dim());
    for (const auto& [a, v] : q) {
      if (!pt.cids[a] || pt.kinds[a] == 0) continue;
      auto& c = cells[{pt.cids[a], pt.kinds[a], sit}];
      c.first += 1;
      c.second += v - mean;
      if (prev_cid) {  // 연계: 카드 점수가 설명한 몫(그 후보 − 후보 평균)을 뺀 나머지
        auto& x = combos[{prev_cid, prev_kind, pt.cids[a], pt.kinds[a]}];
        x.first += 1;
        x.second += (v - mean) - (cv_of(a) - mean_cv);
      }
    }
    if (chosen_q >= 0) {
      auto& rg = regret[{pt.hint, pt.kinds[chosen_opt]}];
      rg.first += best - chosen_q;
      rg.second += 1;
    }
    ++trained;
    if ((g + 1) % 100 == 0) {
      std::printf("  %d판: 갈래 %d개(거부 %d), 칸 %zu개\n", g + 1, branches, rejected, cells.size());
      std::fflush(stdout);
      wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(games + trained)).num("branches", branches)
                      .num("cells", static_cast<double>(cells.size())));
    }
    if ((g + 1) % 1000 == 0) {  // 중간 저장(오래 돌다 죽어도 남게)
      save_cells(cells, games + trained, kShrink, out, kNote, &combos, end_table);
      if (want_pstats) save_pick_stats(pstats, opt.pick_stats);
      if (samples.is_open()) samples.flush();
    }
  };
  // 판은 여러 스레드로(--threads), 표에 더하기는 판 순서대로: 스레드 수와 상관없이 같은 결과
  in_batches<Res>(opt.games, compute, apply);
  games += trained;
  save_cells(cells, games, kShrink, out, kNote, &combos, end_table);
  if (want_pstats) save_pick_stats(pstats, opt.pick_stats);
  std::ofstream rp(rep, std::ios::binary);
  rp << "# 갈라 보기\n\n- 셀프 플레이(덱 풀 `" << (opt.pool.empty() ? "구축덱" : opt.pool + "*") << "` " << pool.size() << "개) 이번 " << trained
     << "판(누적 " << games << "판), 갈래 " << branches << "개(거부 " << rejected << "), 갈래가 모두 같아 버린 지점 " << flat << "개, 실패 " << failed << "판, 비교 시점 " << opt.horizon
     << "턴 뒤 V\n\n";
  rp << "## 결정 종류별 후회(가장 좋은 후보 V − 고른 후보 V, 이번 실행)\n\n| 요청 | 고른 행동 | 횟수 | 평균 후회 |\n| --- | --- | --- | --- |\n";
  std::vector<std::pair<double, std::pair<uint32_t, uint32_t>>> rows;
  for (const auto& [k, v] : regret) rows.push_back({v.first / v.second, k});
  std::sort(rows.rbegin(), rows.rend());
  for (const auto& [avg, k] : rows) {
    char line[256];
    const char* hn = hint_name(k.first);
    std::snprintf(line, sizeof line, "| %s | %s | %d | %.4f |\n", hn ? hn : ("힌트 " + std::to_string(k.first)).c_str(), kind_name(k.second).c_str(),
                  regret[k].second, avg);
    rp << line;
  }
  // 칸: 축소 보정한 이득이 큰/작은 것
  struct Row {
    double rel;
    uint32_t cid, kind, sit;
    double n;
  };
  std::vector<Row> cr;
  for (const auto& [k, v] : cells)
    if (opt.both || (std::get<1>(k) >= 32) == opt.picks)  // 이번에 갈라 본 쪽(행동 또는 카드 고르기, --both면 둘 다)만
      cr.push_back({v.second / (v.first + kShrink), std::get<0>(k), std::get<1>(k), std::get<2>(k), v.first});
  std::sort(cr.begin(), cr.end(), [](const Row& a, const Row& b) { return a.rel > b.rel; });
  static const char* kSits[] = {"초반·상대 턴", "초반·내 턴", "중반·상대 턴", "중반·내 턴", "후반·상대 턴", "후반·내 턴"};
  auto table = [&](const char* title, auto begin, auto end) {
    rp << "\n## " << title << "\n\n| 카드 | 행동 | 상황 | 횟수 | 값 |\n| --- | --- | --- | --- | --- |\n";
    int k = 0;
    for (auto it = begin; it != end && k < 30; ++it, ++k) {
      char line[512];
      std::snprintf(line, sizeof line, "| %s | %s | %s | %.0f | %+.4f |\n", wxfuzz::real_db().name_of(it->cid).c_str(), kind_name(it->kind).c_str(),
                    it->sit < 6 ? kSits[it->sit] : "?", it->n, it->rel);
      rp << line;
    }
  };
  table("좋은 후보(위 30)", cr.begin(), cr.end());
  table("나쁜 후보(아래 30)", cr.rbegin(), cr.rend());
  // 연계: 축소 보정한 나머지 이득이 큰/작은 것
  struct XRow {
    double rel;
    uint32_t pcid, pkind, cid, kind;
    double n;
  };
  std::vector<XRow> xr;
  for (const auto& [k, v] : combos)
    xr.push_back({v.second / (v.first + kShrink), std::get<0>(k), std::get<1>(k), std::get<2>(k), std::get<3>(k), v.first});
  std::sort(xr.begin(), xr.end(), [](const XRow& a, const XRow& b) { return a.rel > b.rel; });
  auto xtable = [&](const char* title, auto begin, auto end) {
    rp << "\n## " << title << "\n\n| 직전 | → 다음 | 횟수 | 값 |\n| --- | --- | --- | --- |\n";
    int k = 0;
    for (auto it = begin; it != end && k < 30; ++it, ++k) {
      char line[640];
      std::snprintf(line, sizeof line, "| %s(%s) | %s(%s) | %.0f | %+.4f |\n", wxfuzz::real_db().name_of(it->pcid).c_str(), kind_name(it->pkind).c_str(),
                    wxfuzz::real_db().name_of(it->cid).c_str(), kind_name(it->kind).c_str(), it->n, it->rel);
      rp << line;
    }
  };
  xtable("좋은 연계(위 30)", xr.begin(), xr.end());
  xtable("나쁜 연계(아래 30)", xr.rbegin(), xr.rend());
  std::printf("갈라 보기: %d판(누적 %lld판), 갈래 %d개(거부 %d), 칸 %zu개, 연계 칸 %zu개 → %s\n", trained, games, branches, rejected, cells.size(),
              combos.size(), out.c_str());
  if (samples.is_open()) std::printf("행동 이득 기록: 후보 %lld줄 → %s\n", samples.rows(), opt.samples.c_str());
  return trained;
}

// V 상태 기록(3-4c): 셀프 플레이 판의 상태를 판 특징만으로(SampleWriter board_only) 쌓는다. 줄: 묶음 = 판 시드, u8 = 자리, 값 = 그 자리가 이겼나.
// 판 수는 <기록>.games에 두어 다음 실행이 다른 판(시드)부터 둔다
int run_states(const Options& opt) {
  const std::string path = opt.states.empty() ? wxtest::data_dir() + "/ai/data/samples/value.wxs" : opt.states;
  const std::vector<std::string> pool = pool_of(opt);
  if (pool.empty()) {
    std::printf("FAIL value-states: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  SampleWriter w;
  std::string why;
  if (!w.open(path, why, true)) {
    std::printf("FAIL value-states: %s\n", why.c_str());
    return 0;
  }
  const std::string count_path = path + ".games";
  std::error_code ec;
  const long long games0 = std::filesystem::exists(path, ec) ? std::atoll(read_file(count_path).c_str()) : 0;
  const int every = std::max(1, opt.every);
  int trained = 0, failed = 0;
  const auto started = std::chrono::steady_clock::now();
  in_batches<Game>(
      opt.games, [&](int g, Game& r) { r.ok = play_game(mix(opt.seed * 6364136223846793005ull + games0 + g), pool, r.st, r.winner); },
      [&](int g, Game& r) {
        emit_progress("상태 기록", g + 1, opt.games, started);
        if (!r.ok) {
          ++failed;
          return;
        }
        const uint64_t id = mix(opt.seed * 6364136223846793005ull + games0 + g);
        for (int p = 0; p < 2; ++p)
          for (size_t i = 0; i < r.st[p].size(); ++i)  // 판·자리마다 시작 위치를 달리해 every개 중 하나
            if ((i + mix(id + p)) % every == 0) w.row(id, p == 1, p == r.winner ? 1.0f : 0.0f, r.st[p][i].x, nullptr);
        ++trained;
        if ((g + 1) % 200 == 0) {
          std::printf("  %d판: 상태 %lld줄\n", g + 1, w.rows());
          std::fflush(stdout);
          wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(games0 + trained)).num("rows", static_cast<double>(w.rows())));
        }
      });
  w.flush();
  std::ofstream(count_path, std::ios::binary) << (games0 + trained) << "\n";
  wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(games0 + trained)).num("rows", static_cast<double>(w.rows())));
  if (!opt.report.empty()) {
    std::ofstream r(opt.report, std::ios::binary);
    r << "# V 상태 기록\n\n- `" << path << "`: 이번 " << trained << "판(실패 " << failed << "판), 상태 " << w.rows() << "줄(" << every
      << "개 중 하나), 누적 " << (games0 + trained) << "판\n- 트리 V 학습: `wx_runner --fit-value " << path << "`\n";
  }
  std::printf("V 상태 기록: %d판(누적 %lld판, 실패 %d), 상태 %lld줄 → %s\n", trained, games0 + trained, failed, w.rows(), path.c_str());
  return trained;
}

// V 진단(--check-value): 갈라 보기와 같은 지점·갈래를 판 끝까지 두고, 「h턴 뒤 V가 매긴 순서」가 실제 승패 순서와 맞는지 잰다.
// 기준으로 특징 하나(life_diff)도 같은 식으로 잰다. 합계는 out(기본 ai/data/value_check.json)에 이어 쌓는다
int run_check_value(const Options& opt) {
  const std::string vpath = opt.value.empty() ? wxtest::data_dir() + "/ai/data/value.json" : opt.value;
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/value_check.json" : opt.out;
  const std::string rep = opt.report.empty() ? wxtest::data_dir() + "/ai/reports/value_check.md" : opt.report;
  const std::vector<std::string> pool = pool_of(opt);
  if (pool.empty()) {
    std::printf("FAIL check-value: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  Model m;
  m.w.assign(wxai_features(nullptr, nullptr, 0), 0.0);
  load(m, read_file(vpath));
  if (m.games == 0) {
    std::printf("FAIL check-value: 판 평가 함수가 없음(먼저 --learn-value)\n");
    return 0;
  }
  const int H = std::max(1, opt.horizon);
  size_t life_i = m.w.size();
  for (size_t i = 0; i < m.w.size(); ++i)
    if (std::string(wxai_feature_name(i)) == "life_diff") life_i = i;
  // 판정자(0 = V, 1 = life_diff) × 비교 턴(1..H)마다 합계
  struct Acc {
    double pairs = 0, agree = 0, ties = 0;  // 승패가 갈린 갈래 쌍, 순서가 맞은 쌍, 값이 같은 쌍
    double top = 0, top_n = 0;              // 값 1등 갈래 승 − 꼴등 갈래 승(값이 다 같지 않은 지점)
    double n = 0, sv = 0, sw = 0, svv = 0, sww = 0, svw = 0;  // 지점 안에서 가운데로 맞춘 값·승패(상관계수)
    double lpairs = 0, lagree = 0, lties = 0;  // 두 갈래 모두 그 턴에 아직 진행 중인 쌍만(끝난 갈래는 값이 승패라 일치율을 부풀린다)
    double ended = 0, alts = 0;                // 그 턴 전에 끝난 갈래 수, 갈래 수
  };
  std::vector<Acc> acc(2 * static_cast<size_t>(H));
  long long games = 0, points = 0, split = 0;  // 누적 판, 갈래가 2개 이상 끝난 지점, 그중 승패가 갈린 지점
  {
    const std::string old = read_file(out);
    if (!old.empty()) {
      auto num = [&](const char* key) {
        const size_t k = old.find(std::string("\"") + key + "\"");
        return k == std::string::npos ? -1.0 : std::strtod(old.c_str() + old.find(':', k) + 1, nullptr);
      };
      const size_t at = old.find("\"rows\"");
      if (at == std::string::npos || static_cast<int>(num("version")) != 2) {
        std::printf("FAIL check-value: %s는 옛 형식. 처음부터 다시 쌓는다\n", out.c_str());
        return 0;
      }
      if (static_cast<int>(num("horizon")) != H) {
        std::printf("FAIL check-value: %s의 비교 턴이 지금(%d)과 다름. 처음부터 하거나 같은 비교 턴으로\n", out.c_str(), H);
        return 0;
      }
      games = static_cast<long long>(num("games"));
      points = static_cast<long long>(num("points"));
      split = static_cast<long long>(num("split"));
      const char* p = old.c_str() + at + 6;
      for (auto& a : acc)
        for (double* f : {&a.pairs, &a.agree, &a.ties, &a.top, &a.top_n, &a.n, &a.sv, &a.sw, &a.svv, &a.sww, &a.svw, &a.lpairs, &a.lagree,
                          &a.lties, &a.ended, &a.alts}) {
          while (*p && !(std::isdigit(static_cast<unsigned char>(*p)) || *p == '-')) ++p;
          char* e = nullptr;
          *f = std::strtod(p, &e);
          p = e;
        }
    }
  }
  constexpr size_t kMaxAlts = 4;  // 고른 것 + 무작위 3개(갈래마다 판 끝까지 둔다)
  int trained = 0, failed = 0;
  const auto started = std::chrono::steady_clock::now();
  struct Res {
    bool failed = false;
    // 갈래마다 (비교 턴마다 [V, life_diff], 이겼나)와 판 특징을 남긴 비교 턴 수(그 뒤는 끝남)
    std::vector<std::pair<std::vector<std::array<double, 2>>, double>> q;
    std::vector<size_t> live;
  };
  auto compute = [&](int g, Res& res) {
    const uint64_t seed = mix(opt.seed * 2147483647ull + games + g);
    const uint64_t h = mix(seed);
    const std::string& d0 = pool[h % pool.size()];
    const std::string& d1 = pool[(h >> 32) % pool.size()];
    std::vector<wxaimatch::Branch::Point> pts;
    wxaimatch::Branch base;
    base.points = &pts;
    wxaimatch::Summary sum;
    std::string why;
    if (!wxaimatch::play(seed, d0, d1, true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &base)) {
      res.failed = true;
      return;
    }
    std::vector<size_t> cand;
    for (size_t i = 0; i < pts.size(); ++i)
      if (pts[i].type == WX_REQ_SELECT_ACTION && pts[i].kinds.size() >= 2) cand.push_back(i);
    if (cand.empty()) return;
    uint64_t r = mix(h ^ 0x5bd1e995);
    const auto& pt = pts[cand[r % cand.size()]];
    std::vector<uint32_t> alts;
    for (uint32_t i = 0; i < pt.kinds.size(); ++i)
      if (i != pt.chosen) alts.push_back(i);
    for (size_t i = alts.size(); i > 1; --i) {
      r = mix(r);
      std::swap(alts[i - 1], alts[r % i]);
    }
    if (alts.size() > kMaxAlts - 1) alts.resize(kMaxAlts - 1);
    alts.insert(alts.begin(), pt.chosen);
    for (uint32_t a : alts) {
      wxaimatch::Branch br;
      br.at = pt.index;
      br.pick = a;
      br.horizon = H;
      br.to_end = true;
      wxaimatch::Summary s2;
      std::string w2;
      const bool ok = wxaimatch::play(seed, d0, d1, true, 0, w2, s2, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &br);
      if (br.rejected || !ok || !br.ended) continue;
      const double w = br.winner == pt.seat ? 1.0 : 0.0;
      std::vector<std::array<double, 2>> vals(static_cast<size_t>(H));
      for (int k = 0; k < H; ++k) {
        if (k < static_cast<int>(br.xs.size())) {
          const auto& x = br.xs[static_cast<size_t>(k)];
          vals[static_cast<size_t>(k)] = {m.v(x), life_i < x.size() ? x[life_i] : 0.0};
        } else {  // 판이 그 전에 끝났으면 승패 그대로
          vals[static_cast<size_t>(k)] = {w, w ? 1e3 : -1e3};
        }
      }
      res.q.emplace_back(std::move(vals), w);
      res.live.push_back(br.xs.size());
    }
  };
  auto conc = [](const Acc& c) { return c.pairs > 0 ? (c.agree + 0.5 * c.ties) / c.pairs : 0.5; };
  auto lconc = [](const Acc& c) { return c.lpairs > 0 ? (c.lagree + 0.5 * c.lties) / c.lpairs : 0.5; };
  auto apply = [&](int g, Res& res) {
    emit_progress("V 진단", g + 1, opt.games, started);
    if (res.failed) {
      ++failed;
      return;
    }
    ++trained;
    const auto& q = res.q;
    if (q.size() >= 2) {
      ++points;
      bool any_split = false;
      for (size_t a = 0; a < q.size(); ++a)
        for (size_t b = a + 1; b < q.size(); ++b) any_split |= q[a].second != q[b].second;
      split += any_split;
      double mw = 0;
      for (const auto& e : q) mw += e.second / q.size();
      for (int k = 0; k < H; ++k)
        for (int j = 0; j < 2; ++j) {
          Acc& c = acc[static_cast<size_t>(j * H + k)];
          auto val = [&](size_t a) { return q[a].first[static_cast<size_t>(k)][static_cast<size_t>(j)]; };
          auto alive = [&](size_t a) { return res.live[a] > static_cast<size_t>(k); };
          for (size_t a = 0; a < q.size(); ++a) {
            c.alts += 1;
            c.ended += !alive(a);
          }
          for (size_t a = 0; a < q.size(); ++a)
            for (size_t b = a + 1; b < q.size(); ++b) {
              if (q[a].second == q[b].second) continue;
              const double dv = val(a) - val(b), dw = q[a].second - q[b].second;
              const bool tie = std::fabs(dv) < 1e-9, agree = !tie && (dv > 0) == (dw > 0);
              c.pairs += 1;
              c.ties += tie;
              c.agree += agree;
              if (alive(a) && alive(b)) {
                c.lpairs += 1;
                c.lties += tie;
                c.lagree += agree;
              }
            }
          size_t hi = 0, lo = 0;
          for (size_t a = 1; a < q.size(); ++a) {
            if (val(a) > val(hi)) hi = a;
            if (val(a) < val(lo)) lo = a;
          }
          if (val(hi) - val(lo) > 1e-9) {
            c.top += q[hi].second - q[lo].second;
            c.top_n += 1;
          }
          if (j == 0) {  // 상관계수는 V만(life_diff는 끝난 갈래에 ±1000을 넣어 의미가 없다)
            double mv = 0;
            for (size_t a = 0; a < q.size(); ++a) mv += val(a) / q.size();
            for (size_t a = 0; a < q.size(); ++a) {
              const double v = val(a) - mv, w = q[a].second - mw;
              c.n += 1, c.sv += v, c.sw += w, c.svv += v * v, c.sww += w * w, c.svw += v * w;
            }
          }
        }
    }
    if ((g + 1) % 100 == 0) {
      const Acc& v = acc[static_cast<size_t>(H - 1)];
      const Acc& l = acc[static_cast<size_t>(2 * H - 1)];
      std::printf("  %d판: 지점 %lld(승패 갈림 %lld), %d턴 뒤 순서 일치(진행 중 쌍) V %.1f%% · life_diff %.1f%%\n", g + 1, points, split, H,
                  100 * lconc(v), 100 * lconc(l));
      std::fflush(stdout);
      wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(games + trained)).num("concord", lconc(v)).num("concord_life", lconc(l)));
    }
  };
  in_batches<Res>(opt.games, compute, apply);
  games += trained;
  {
    std::ostringstream s;
    s << "{\n  \"note\": \"V 진단 합계(wx_runner --check-value). rows: V 1..horizon, life_diff 1..horizon마다 [쌍, 맞음, 같음, 1등−꼴등 합, 그 지점 수, n, Σv, Σw, Σv², Σw², Σvw, "
         "진행 중 쌍, 맞음, 같음, 끝난 갈래, 갈래]\",\n  \"version\": 2,\n"
      << "  \"horizon\": " << H << ",\n  \"games\": " << games << ",\n  \"points\": " << points << ",\n  \"split\": " << split << ",\n  \"rows\": [";
    for (size_t i = 0; i < acc.size(); ++i) {
      const Acc& a = acc[i];
      s << (i ? ",\n    [" : "\n    [");
      bool first = true;
      for (double f : {a.pairs, a.agree, a.ties, a.top, a.top_n, a.n, a.sv, a.sw, a.svv, a.sww, a.svw, a.lpairs, a.lagree, a.lties, a.ended, a.alts}) {
        char buf[48];
        std::snprintf(buf, sizeof buf, "%.17g", f);
        s << (first ? "" : ", ") << buf;
        first = false;
      }
      s << "]";
    }
    s << "\n  ]\n}\n";
    if (std::filesystem::path(out).has_parent_path()) std::filesystem::create_directories(std::filesystem::path(out).parent_path());
    std::ofstream(out, std::ios::binary) << s.str();
  }
  // 순서 일치율의 표준오차(쌍이 지점 안에서 묶여 있어 실제보다 조금 작게 나온다)
  auto se = [&](const Acc& c) { return c.pairs > 0 ? std::sqrt(conc(c) * (1 - conc(c)) / c.pairs) : 0.0; };
  auto lse = [&](const Acc& c) { return c.lpairs > 0 ? std::sqrt(lconc(c) * (1 - lconc(c)) / c.lpairs) : 0.0; };
  if (std::filesystem::path(rep).has_parent_path()) std::filesystem::create_directories(std::filesystem::path(rep).parent_path());
  std::ofstream rp(rep, std::ios::binary);
  rp << "# V 진단\n\n- 셀프 플레이(덱 풀 " << pool.size() << "개) 누적 " << games << "판(이번 " << trained << "판, 실패 " << failed
     << "판). 판마다 행동 선택 하나를 골라 고른 것 + 무작위 3개 갈래를 **판 끝까지** 두었다\n"
     << "- V: `" << vpath << "`(" << (m.tree.empty() ? "선형" : "트리") << ", 학습 " << m.games << "판)\n"
     << "- 지점 " << points << "개 중 갈래끼리 승패가 갈린 지점 " << split << "개(" << (points ? 100.0 * split / points : 0.0)
     << "%). 나머지 지점은 무엇을 골라도 승패가 같았다\n\n"
     << "## 순서 일치율(승패가 갈린 갈래 쌍에서, 이긴 갈래의 값이 더 높았나)\n\n"
     << "50% = 동전 던지기. 갈래마다 판 끝까지 한 번만 두어서 승패에 운이 섞이므로 완벽한 판정자도 100%는 안 나온다. **life_diff 한 특징과 비교**해서 본다.\n"
     << "**진행 중 쌍**은 두 갈래 모두 그 턴에 아직 판이 안 끝난 쌍만이다(끝난 갈래는 값이 실제 승패라 「전체」 일치율을 부풀린다). 판정은 이쪽으로 한다.\n\n"
     << "| 비교 턴 | 진행 중 쌍: V | 진행 중 쌍: life_diff | 진행 중 쌍 수 | 전체: V | 전체: life_diff | 전체 쌍 | 끝난 갈래 | V 상관계수 | V 1등−꼴등 승률 차 |\n"
     << "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n";
  for (int k = 0; k < H; ++k) {
    const Acc& v = acc[static_cast<size_t>(k)];
    const Acc& l = acc[static_cast<size_t>(H + k)];
    const double cov = v.n > 0 ? v.svw / v.n - (v.sv / v.n) * (v.sw / v.n) : 0;
    const double vv = v.n > 0 ? v.svv / v.n - (v.sv / v.n) * (v.sv / v.n) : 0, ww = v.n > 0 ? v.sww / v.n - (v.sw / v.n) * (v.sw / v.n) : 0;
    const double corr = vv > 0 && ww > 0 ? cov / std::sqrt(vv * ww) : 0;
    char line[512];
    std::snprintf(line, sizeof line, "| %d턴 뒤 | %.1f%% ± %.1f | %.1f%% ± %.1f | %.0f | %.1f%% ± %.1f | %.1f%% ± %.1f | %.0f | %.1f%% | %+.3f | %+.1f%%p |\n", k + 1,
                  100 * lconc(v), 100 * lse(v), 100 * lconc(l), 100 * lse(l), v.lpairs, 100 * conc(v), 100 * se(v), 100 * conc(l), 100 * se(l), v.pairs,
                  v.alts > 0 ? 100 * v.ended / v.alts : 0.0, corr, v.top_n > 0 ? 100 * v.top / v.top_n : 0.0);
    rp << line;
  }
  rp << "\n## 읽는 법\n\n"
     << "- V가 life_diff보다 확실히 높지 않으면 V는 라이프 차 이상을 거의 못 본다 → 갈라 보기 이득·카드 점수표·행동 이득 모델이 모두 이 수준에 묶인다.\n"
     << "- 비교 턴이 늘수록 일치율이 오르면 갈라 보기 비교 턴(horizon)을 늘리는 게 싸게 먹힌다.\n"
     << "- 「1등−꼴등」은 V가 가장 좋다고 본 갈래와 가장 나쁘다고 본 갈래의 실제 승률 차다(클수록 V로 고르면 이득).\n";
  std::printf("V 진단: %d판(누적 %lld판), 지점 %lld(승패 갈림 %lld), %d턴 뒤 순서 일치(진행 중 쌍) V %.1f%% · life_diff %.1f%% → %s\n", trained, games, points,
              split, H, 100 * lconc(acc[static_cast<size_t>(H - 1)]), 100 * lconc(acc[static_cast<size_t>(2 * H - 1)]), rep.c_str());
  return trained;
}

int run(const Options& opt) {
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/value.json" : opt.out;
  const std::string rep = opt.report.empty() ? wxtest::data_dir() + "/ai/reports/value.md" : opt.report;
  const std::vector<std::string> pool = pool_of(opt);  // --built: 시험 덱 뺀 구축덱
  if (pool.empty()) {
    std::printf("FAIL value: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  Model m;
  m.w.assign(wxai_features(nullptr, nullptr, 0), 0.0);
  const std::string old_v = read_file(out);
  if (old_v.find("\"wx-gbdt-1\"") != std::string::npos) {
    std::printf("FAIL value: %s는 트리 V(--fit-value로 만든다). --learn-value는 선형 V만\n", out.c_str());
    return 0;
  }
  load(m, old_v);
  m.fix.assign(m.w.size(), 0);
  for (const auto& [names, f] : {std::pair{&opt.drop, 2}, std::pair{&opt.nonneg, 1}, std::pair{&opt.nonpos, -1}}) {
    std::stringstream ss(*names);
    for (std::string n; std::getline(ss, n, ',');)
      for (size_t i = 0; i < m.w.size(); ++i)
        if (n == wxai_feature_name(i)) m.fix[i] = f;
  }
  m.clamp();

  // 검증 판: 학습과 다른 시드. AI는 아직 V를 쓰지 않으므로 상태는 V와 상관없다(한 번만 모은다)
  std::vector<Sample> holdout;
  int failed = 0;
  const auto started = std::chrono::steady_clock::now();
  const int all = opt.holdout + opt.games;
  in_batches<Game>(
      opt.holdout, [&](int i, Game& r) { r.ok = play_game(mix(opt.seed * 7919 + 900000000ull + i), pool, r.st, r.winner); },
      [&](int i, Game& r) {
        emit_progress("검증 판", i + 1, all, started);
        if (!r.ok) {
          ++failed;
          return;
        }
        for (int p = 0; p < 2; ++p)
          for (auto& s : r.st[p]) holdout.push_back({std::move(s.x), p == r.winner ? 1.0f : 0.0f, s.turn});
      });
  const Metrics before = evaluate(m, holdout);
  std::printf("검증 %zu상태: 학습 전 로그 손실 %.4f, 정확도 %.1f%%\n", holdout.size(), before.logloss, before.acc * 100);
  std::fflush(stdout);
  wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(m.games)).num("logloss", before.logloss).num("acc", before.acc));

  int trained = 0;
  // 판은 여러 스레드로 두고 TD 갱신은 판 순서대로(AI가 V를 쓰지 않아 판은 V와 상관없다: 스레드 수와 상관없이 같은 결과)
  const long long games0 = m.games;
  in_batches<Game>(
      opt.games, [&](int g, Game& r) { r.ok = play_game(mix(opt.seed * 104729 + games0 + g), pool, r.st, r.winner); },
      [&](int g, Game& r) {
        emit_progress("학습", opt.holdout + g + 1, all, started);
        if (!r.ok) {
          ++failed;
          return;
        }
        for (int p = 0; p < 2; ++p) td_update(m, r.st[p], p == r.winner ? 1.0 : 0.0, opt.lambda, opt.alpha);
        ++trained;
        if ((g + 1) % 200 == 0) {
          const Metrics now = evaluate(m, holdout);
          std::printf("  %d판: 검증 로그 손실 %.4f, 정확도 %.1f%%\n", g + 1, now.logloss, now.acc * 100);
          std::fflush(stdout);
          wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(m.games + trained)).num("logloss", now.logloss).num("acc", now.acc));
        }
      });
  m.games += trained;
  save(m, out, opt.lambda);

  const Metrics after = evaluate(m, holdout);
  wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(m.games)).num("logloss", after.logloss).num("acc", after.acc));
  std::ofstream r(rep, std::ios::binary);
  r << "# 판 평가 함수 V\n\n";
  r << "- 학습: 셀프 플레이(AI 대 AI, 덱 풀 `" << opt.pool << "*` " << pool.size() << "개) " << trained << "판(누적 " << m.games
    << "판), TD(λ=" << opt.lambda << "), 학습률 " << opt.alpha << ", 실패 " << failed << "판\n";
  r << "- 검증: 학습에 안 쓴 " << opt.holdout << "판의 결정 " << holdout.size() << "개(자리마다 그 자리가 이겼나)\n\n";
  r << "| | 로그 손실(낮을수록 좋음, 동전 던지기 0.693) | 정확도 | 턴 1~4 | 턴 5~8 | 턴 9~ |\n| --- | --- | --- | --- | --- | --- |\n";
  for (const auto& [name, mt] : {std::pair{"학습 전", before}, std::pair{"학습 후", after}}) {
    char line[256];
    std::snprintf(line, sizeof line, "| %s | %.4f | %.1f%% | %.1f%% | %.1f%% | %.1f%% |\n", name, mt.logloss, mt.acc * 100,
                  mt.acc_stage[0] * 100, mt.acc_stage[1] * 100, mt.acc_stage[2] * 100);
    r << line;
  }
  r << "\n## 가중치(클수록 이기는 쪽)\n\n| 특징 | 가중치 |\n| --- | --- |\n";
  std::vector<size_t> idx(m.w.size());
  for (size_t i = 0; i < idx.size(); ++i) idx[i] = i;
  std::sort(idx.begin(), idx.end(), [&](size_t a, size_t b) { return std::fabs(m.w[a]) > std::fabs(m.w[b]); });
  for (size_t i : idx) {
    char line[128];
    std::snprintf(line, sizeof line, "| %s | %+.3f |\n", wxai_feature_name(i), m.w[i]);
    r << line;
  }
  std::printf("학습 후: 검증 로그 손실 %.4f, 정확도 %.1f%% (턴 1~4 %.1f%%, 5~8 %.1f%%, 9~ %.1f%%)\n", after.logloss, after.acc * 100,
              after.acc_stage[0] * 100, after.acc_stage[1] * 100, after.acc_stage[2] * 100);
  return trained;
}

int run_stats(const Options& opt) {
  const std::vector<std::string> pool = pool_of(opt);
  if (pool.empty()) return 0;
  if (std::string why; !wxaimatch::set_policy(opt.policy, "", 0, why)) {
    std::printf("FAIL value-stats: %s\n", why.c_str());
    return 0;
  }
  const size_t n = wxai_features(nullptr, nullptr, 0);
  size_t ia = 0, ie = 0, it = 0;
  for (size_t i = 0; i < n; ++i) {
    if (std::string(wxai_feature_name(i)) == "my_arts") ia = i;
    if (std::string(wxai_feature_name(i)) == "my_ena") ie = i;
    if (std::string(wxai_feature_name(i)) == "turn") it = i;
  }
  std::vector<double> end_sum[2];  // 판 끝 마지막 상태: [0] 진 쪽, [1] 이긴 쪽
  end_sum[0].assign(n, 0);
  end_sum[1].assign(n, 0);
  int ends = 0, played = 0;
  std::map<std::pair<int, int>, std::pair<int, int>> cell;  // (턴 구간, 남은 아츠) → (상태 수, 이긴 수)
  std::map<std::tuple<std::string, int, int>, std::array<int, 2>> lv;  // (덱, 판 끝 턴 구간, 판 끝 센터 레벨) → [진 쪽, 이긴 쪽] 수
  for (int g = 0; g < opt.games; ++g) {
    std::vector<State> st[2];
    int winner = 0;
    std::string decks[2];
    if (!play_game(mix(opt.seed * 31337 + g), pool, st, winner, decks)) continue;
    ++played;
    for (int p = 0; p < 2; ++p) {
      if (st[p].empty()) continue;
      const auto& x = st[p].back().x;
      for (size_t i = 0; i < n; ++i) end_sum[p == winner][i] += x[i];
      const int et = st[p].back().turn;
      ++lv[{decks[p], et <= 6 ? 0 : et <= 9 ? 1 : 2, static_cast<int>(std::lround(x[3] * 5))}][p == winner];  // 특징 3 = 내 센터 레벨/5
      for (const auto& s : st[p]) {
        const int tb = s.turn <= 4 ? 0 : s.turn <= 8 ? 1 : 2;
        auto& c = cell[{tb, static_cast<int>(std::lround(s.x[ia] * 5))}];
        ++c.first;
        if (p == winner) ++c.second;
      }
    }
    ++ends;
  }
  std::printf("판 %d개. 판 끝(각 자리의 마지막 결정) 평균: 특징 | 진 쪽 | 이긴 쪽\n", played);
  for (size_t i = 0; i < n; ++i)
    std::printf("  %-15s %7.3f %7.3f\n", wxai_feature_name(i), end_sum[0][i] / ends, end_sum[1][i] / ends);
  std::printf("남은 아츠(×5 = 장수) %.2f / %.2f, 에나(×10) %.2f / %.2f, 턴(×20) %.2f / %.2f\n", end_sum[0][ia] / ends * 5,
              end_sum[1][ia] / ends * 5, end_sum[0][ie] / ends * 10, end_sum[1][ie] / ends * 10, end_sum[0][it] / ends * 20,
              end_sum[1][it] / ends * 20);
  std::printf("턴 구간 × 남은 아츠 → 승률(상태 수)\n");
  static const char* kStage[] = {"턴 1~4", "턴 5~8", "턴 9~"};
  for (const auto& [k, v] : cell)
    std::printf("  %s 아츠 %d장: %.1f%% (%d)\n", kStage[k.first], k.second, 100.0 * v.second / v.first, v.first);
  // 레벨이 멈춘 채 진 판(보상 설계 판단용): 덱·판 끝 턴 구간마다 센터 레벨 분포
  std::printf("덱 × 판 끝 턴 구간 × 센터 레벨 → 진 쪽 / 이긴 쪽 판 수\n");
  static const char* kEnd[] = {"턴 ~6", "턴 7~9", "턴 10~"};
  for (const auto& [k, v] : lv)
    std::printf("  %s %s 레벨 %d: %d / %d\n", std::get<0>(k).c_str(), kEnd[std::get<1>(k)], std::get<2>(k), v[0], v[1]);
  return played;
}

bool run_fit_picks(const std::string& table, const std::vector<std::string>& stats, const std::string& report) {
  const size_t F = pick_dim();
  PickStats ps;
  for (const auto& path : stats)
    if (!load_pick_stats(ps, read_file(path))) {
      std::printf("FAIL fit-picks: %s를 읽지 못함(특징 수 %zu)\n", path.c_str(), F);
      return false;
    }
  // 모든 종류 공통(리지 kLambdaG) → 종류마다 그 나머지(리지 kLambdaK, 횟수가 적은 종류는 공통에 가깝게)
  constexpr double kLambdaG = 20, kLambdaK = 100, kMinKind = 200;
  PickStat all;
  all.xx.assign(F * F, 0);
  all.xy.assign(F, 0);
  for (const auto& [k, s] : ps) {
    all.n += s.n;
    all.yy += s.yy;
    for (size_t i = 0; i < F; ++i) all.xy[i] += s.xy[i];
    for (size_t i = 0; i < F * F; ++i) all.xx[i] += s.xx[i];
  }
  if (all.n < 1) {
    std::printf("FAIL fit-picks: 합계가 비었음\n");
    return false;
  }
  const std::vector<double> wg = ridge_solve(all.xx, all.xy, kLambdaG);
  std::map<uint32_t, std::vector<double>> wk;
  for (const auto& [k, s] : ps) {
    if (s.n < kMinKind) continue;
    std::vector<double> rb(F);
    for (size_t i = 0; i < F; ++i) {
      rb[i] = s.xy[i];
      for (size_t j = 0; j < F; ++j) rb[i] -= s.xx[i * F + j] * wg[j];
    }
    wk[k] = ridge_solve(s.xx, rb, kLambdaK);
  }
  // 표에 쓰기: "pick_model" 한 줄(cells 앞). 있던 줄은 바꾼다
  std::string t = read_file(table);
  const size_t cells_at = t.find("  \"cells\"");
  if (cells_at == std::string::npos) {
    std::printf("FAIL fit-picks: %s에 cells가 없음\n", table.c_str());
    return false;
  }
  char buf[64];
  auto vec = [&](const std::vector<double>& w) {
    std::string o = "[";
    for (size_t i = 0; i < w.size(); ++i) {
      std::snprintf(buf, sizeof buf, "%s%.6g", i ? ", " : "", w[i]);
      o += buf;
    }
    return o + "]";
  };
  std::string line = "  \"pick_model\": {\"n\": " + std::to_string(static_cast<long long>(all.n)) + ", \"global\": " + vec(wg) + ", \"kinds\": {";
  bool first = true;
  for (const auto& [k, w] : wk) {
    line += (first ? "\"" : ", \"") + std::to_string(k) + "\": " + vec(w);
    first = false;
  }
  line += "}},\n";
  if (const size_t old = t.find("  \"pick_model\""); old != std::string::npos && old < cells_at) t.erase(old, t.find('\n', old) + 1 - old);
  t.insert(t.find("  \"cells\""), line);
  {
    std::ofstream f(table, std::ios::binary);
    f << t;
  }
  // 보고서: 공통 가중치, 종류마다 횟수·설명력(R², 합계 안에서)
  const std::string rep = report.empty() ? wxtest::data_dir() + "/ai/reports/pick_model.md" : report;
  std::ofstream rp(rep, std::ios::binary);
  rp << "# 고르기 모델(A5k)\n\n- 갈라 본 후보 " << static_cast<long long>(all.n) << "개(카드 고르기 지점에서 카드 하나를 바꾼 답), 종류 " << ps.size()
     << "개 중 " << wk.size() << "개는 종류 가중치(" << kMinKind << "개 이상)\n- 이득 y = 그 답의 2턴 뒤 V − 지점 후보 평균, 특징도 지점 안에서 가운데로. 리지 공통 "
     << kLambdaG << ", 종류 " << kLambdaK << "\n\n## 공통 가중치\n\n| 특징 | 가중치 |\n| --- | --- |\n";
  for (size_t i = 0; i < F; ++i) {
    std::snprintf(buf, sizeof buf, "%+.5f", wg[i]);
    rp << "| " << wxai_pick_feature_name(i) << " | " << buf << " |\n";
  }
  rp << "\n## 종류별\n\n| 종류 | 후보 수 | R²(공통) | R²(공통+종류) | 크게 바뀐 특징 |\n| --- | --- | --- | --- | --- |\n";
  for (const auto& [k, s] : ps) {
    const double r2g = s.yy > 0 ? 1 - pick_sse(s, wg) / s.yy : 0;
    double r2k = r2g;
    std::string top;
    if (auto it = wk.find(k); it != wk.end()) {
      std::vector<double> w(F);
      for (size_t i = 0; i < F; ++i) w[i] = wg[i] + it->second[i];
      r2k = s.yy > 0 ? 1 - pick_sse(s, w) / s.yy : 0;
      std::vector<std::pair<double, size_t>> d;
      for (size_t i = 0; i < F; ++i) d.emplace_back(std::fabs(it->second[i]), i);
      std::sort(d.rbegin(), d.rend());
      for (size_t j = 0; j < 3 && j < d.size(); ++j) {
        std::snprintf(buf, sizeof buf, " %+.4f", it->second[d[j].second]);
        top += (j ? ", " : "") + std::string(wxai_pick_feature_name(d[j].second)) + buf;
      }
    }
    char line2[512];
    std::snprintf(line2, sizeof line2, "| %s | %.0f | %.3f | %.3f | %s |\n", kind_name(k).c_str(), s.n, r2g, r2k, top.c_str());
    rp << line2;
  }
  std::printf("고르기 모델: 후보 %.0f개, 종류 %zu개(종류 가중치 %zu개) → %s, 보고서 %s\n", all.n, ps.size(), wk.size(), table.c_str(), rep.c_str());
  return true;
}


// ── 행동 태그(--learn-tags, docs/ai-phase-b.md 3-2) ──

namespace {

using FuncCounts = std::map<std::string, std::map<std::string, int>>;

// "이름": { "키": {"함수": 횟수, ...}, ... } 한 묶음을 읽는다(이 파일이 쓴 형식만)
void load_tag_section(FuncCounts& out, const std::string& json, const char* name) {
  size_t pos = json.find(std::string("\"") + name + "\"");
  if (pos == std::string::npos) return;
  pos = json.find('{', pos);
  while (pos != std::string::npos) {
    const size_t q = json.find_first_not_of(" \t\r\n,", pos + 1);
    if (q == std::string::npos || json[q] != '"') return;  // 묶음 끝('}')
    const size_t q2 = json.find('"', q + 1);
    const size_t open = json.find('{', q2);
    const size_t close = json.find('}', open);
    if (q2 == std::string::npos || open == std::string::npos || close == std::string::npos) return;
    auto& m = out[json.substr(q + 1, q2 - q - 1)];
    for (size_t a = json.find('"', open); a != std::string::npos && a < close;) {
      const size_t b = json.find('"', a + 1);
      m[json.substr(a + 1, b - a - 1)] += std::atoi(json.c_str() + json.find(':', b) + 1);
      a = json.find('"', b + 1);
    }
    pos = close;
  }
}

void write_tag_section(std::ostream& f, const FuncCounts& m) {
  bool first = true;
  for (const auto& [k, fs] : m) {
    f << (first ? "\n" : ",\n") << "    \"" << k << "\": {";
    bool f1 = true;
    for (const auto& [fn, n] : fs) {
      f << (f1 ? "" : ", ") << "\"" << fn << "\": " << n;
      f1 = false;
    }
    f << "}";
    first = false;
  }
  f << "\n  }";
}

int tag_of_counts(const std::map<std::string, int>& fs) {
  std::vector<const char*> names;
  std::vector<int> counts;
  for (const auto& [fn, n] : fs) names.push_back(fn.c_str()), counts.push_back(n);
  return wxai_pick_tag(names.data(), counts.data(), names.size());
}

// 설명 번호 → 「카드 이름 / 능력 k」
std::string desc_label(uint32_t desc) {
  const uint32_t slot = desc % 32;
  const std::string where = slot == 31 ? "LB" : slot >= 16 ? "능력 " + std::to_string(slot - 15) : "문장 " + std::to_string(slot);
  return wxfuzz::real_db().name_of(desc / 32) + " / " + where;
}

std::string funcs_text(const std::map<std::string, int>& fs) {
  std::string t;
  for (const auto& [fn, n] : fs) t += (t.empty() ? "" : ", ") + fn + "×" + std::to_string(n);
  return t;
}

}  // namespace

int run_tags(const Options& opt) {
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/action_tags.json" : opt.out;
  const std::string rep = opt.report.empty() ? wxtest::data_dir() + "/ai/reports/tags.md" : opt.report;
  const std::vector<std::string> pool = pool_of(opt);
  if (pool.empty()) {
    std::printf("FAIL tags: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  wxaimatch::TagLog total;
  long long games = 0;
  {
    const std::string old = read_file(out);
    load_tag_section(total.picks, old, "picks");
    load_tag_section(total.options, old, "options");
    if (const size_t g = old.find("\"games\""); g != std::string::npos) games = std::atoll(old.c_str() + old.find(':', g) + 1);
  }
  struct Res {
    bool failed = false;
    wxaimatch::TagLog log;
  };
  int trained = 0, failed = 0;
  const auto started = std::chrono::steady_clock::now();
  auto compute = [&](int g, Res& res) {
    const uint64_t seed = mix(opt.seed * 2147483647ull + games + g);
    const uint64_t h = mix(seed);
    wxaimatch::Summary sum;
    std::string why;
    res.failed = !wxaimatch::play(seed, pool[h % pool.size()], pool[(h >> 32) % pool.size()], true, 0, why, sum, nullptr,
                                  wxaimatch::Exec::On, nullptr, nullptr, nullptr, &res.log);
  };
  auto apply = [&](int g, Res& res) {
    if (res.failed) {
      ++failed;
    } else {
      for (const auto& [k, fs] : res.log.picks)
        for (const auto& [fn, n] : fs) total.picks[k][fn] += n;
      for (const auto& [k, fs] : res.log.options)
        for (const auto& [fn, n] : fs) total.options[k][fn] += n;
      ++trained;
    }
    emit_progress("행동 태그", g + 1, opt.games, started);
    if ((g + 1) % 100 == 0) {
      std::printf("  %d판: 고르기 %zu개, 선택지 %zu개\n", g + 1, total.picks.size(), total.options.size());
      std::fflush(stdout);
      wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(games + g + 1)).num("cells", static_cast<double>(total.picks.size())));
    }
  };
  in_batches<Res>(opt.games, compute, apply);
  games += opt.games;
  {
    std::ofstream f(out, std::ios::binary);
    f << "{\n  \"note\": \"행동 태그: 효과 처리 기록(wx_set_trace)을 그 효과의 고르기에 이은 것. picks 키 = 설명 번호.힌트.n, "
         "options 키 = 설명 번호.선택지 값 → 함수 → 횟수. wx_runner --learn-tags\",\n";
    f << "  \"games\": " << games << ",\n  \"picks\": {";
    write_tag_section(f, total.picks);
    f << ",\n  \"options\": {";
    write_tag_section(f, total.options);
    f << "\n}\n";
  }
  wxaimatch::reload_action_tags();

  // 보고서
  std::map<int, int> per_tag;
  int unknown = 0;
  for (const auto& [k, fs] : total.picks) {
    const int t = tag_of_counts(fs);
    if (t) ++per_tag[t];
    else ++unknown;
  }
  std::ofstream r(rep, std::ios::binary);
  r << "# 행동 태그\n\n- 셀프 플레이(덱 풀 " << pool.size() << "개) 이번 " << trained << "판(누적 " << games << "판), 실패 " << failed << "판\n";
  r << "- 카드 고르기 " << total.picks.size() << "개(태그 붙음 " << total.picks.size() - unknown << ", 모름 " << unknown << "), 선택지 "
    << total.options.size() << "개\n";
  r << "- 효과가 고른 카드에 실제로 부른 함수(대체 효과가 끼기 전)로 붙인다. 함수가 여럿이면 옮기기 > 상태 > 파워 > 효과 부여 > 공개 순\n";
  r << "\n## 태그별 고르기 수\n\n| 태그 | 고르기 |\n| --- | ---: |\n";
  for (const auto& [t, n] : per_tag) r << "| " << wxai_tag_name(t) << " | " << n << " |\n";
  auto rows = [&](const char* title, const FuncCounts& m, bool pick) {
    r << "\n## " << title << "\n\n| 카드 / 능력 | " << (pick ? "힌트 · n" : "선택지 값") << " | 태그 | 부른 함수 |\n| --- | --- | --- | --- |\n";
    std::vector<std::pair<std::string, std::string>> lines;
    for (const auto& [k, fs] : m) {
      char* end = nullptr;
      const uint32_t desc = static_cast<uint32_t>(std::strtoul(k.c_str(), &end, 10));
      std::string rest = *end == '.' ? end + 1 : "";
      if (pick) {
        const uint32_t hint = static_cast<uint32_t>(std::strtoul(rest.c_str(), &end, 10));
        const char* hn = hint_name(hint);
        rest = std::string(hn ? hn : "힌트 " + std::to_string(hint)) + (*end == '.' ? " · " + std::string(end + 1) : "");
      }
      const int t = tag_of_counts(fs);
      const std::string label = desc_label(desc);
      lines.push_back({label, "| " + label + " | " + rest + " | " + (t ? wxai_tag_name(t) : "?") + " | " + funcs_text(fs) + " |\n"});
    }
    std::stable_sort(lines.begin(), lines.end(), [](const auto& a, const auto& b) { return a.first < b.first; });
    for (const auto& l : lines) r << l.second;
  };
  rows("카드 고르기", total.picks, true);
  rows("선택지 고르기", total.options, false);
  std::printf("행동 태그: %d판(누적 %lld판, 실패 %d), 고르기 %zu개(모름 %d), 선택지 %zu개 → %s\n", trained, games, failed,
              total.picks.size(), unknown, total.options.size(), out.c_str());
  return trained;
}

}  // namespace wxvalue
