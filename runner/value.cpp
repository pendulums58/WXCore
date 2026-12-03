#include "value.h"

#include <algorithm>
#include <cctype>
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

#include "ai_match.h"
#include "card_db.h"
#include "fuzz.h"
#include "wx_ai.h"

namespace wxvalue {

namespace {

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
  void clamp() {
    for (size_t i = 0; i < w.size() && i < fix.size(); ++i)
      if (fix[i] == 2 || (fix[i] == 1 && w[i] < 0) || (fix[i] == -1 && w[i] > 0)) w[i] = 0;
  }
  double v(const std::vector<float>& x) const {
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

// 한 판(AI 대 AI)을 두고 자리마다 판 특징 순서와 승패. 실패하면 false
bool play_game(uint64_t seed, const std::vector<std::string>& pool, std::vector<State> states[2], int& winner) {
  const uint64_t h = mix(seed);
  const std::string& d0 = pool[h % pool.size()];
  const std::string& d1 = pool[(h >> 32) % pool.size()];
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

std::string read_file(const std::string& path);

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

std::string read_file(const std::string& path) {
  std::ifstream f(path, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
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
  const std::vector<std::string> pool = wxaimatch::deck_pool(opt.pool, opt.pool.empty());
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
  for (int g = 0; g < opt.games; ++g) {
    std::vector<State> st[2];
    int winner = 0;
    if (!play_game(mix(opt.seed * 15485863 + games + g), pool, st, winner)) {
      ++failed;
      continue;
    }
    for (int p = 0; p < 2; ++p) add_cells(m, st[p], p == winner ? 1.0 : 0.0, cells);
    ++trained;
    if ((g + 1) % 500 == 0) {
      std::printf("  %d판: 칸 %zu개\n", g + 1, cells.size());
      std::fflush(stdout);
    }
  }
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

// 행동 종류(0~7) 또는 카드 고르기 칸 종류(32 + 힌트 = 내 카드, 96 + 힌트 = 상대 카드, A5i)
std::string kind_name(uint32_t k) {
  static const char* kKinds[] = {"끝", "시그니", "치움", "사용", "【起】", "그로우", "키", "레조나"};
  if (k < 8) return kKinds[k];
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

}  // namespace

int run_branch(const Options& opt) {
  const std::string vpath = opt.value.empty() ? wxtest::data_dir() + "/ai/data/value.json" : opt.value;
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/card_values.json" : opt.out;
  const std::string rep =
      opt.report.empty() ? wxtest::data_dir() + (opt.picks ? "/ai/reports/branch_picks.md" : "/ai/reports/branch.md") : opt.report;
  const std::vector<std::string> pool = wxaimatch::deck_pool(opt.pool, opt.pool.empty());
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
  // 끝내기 기준 표: --vs-end로 시작했거나 이미 그런 표에 이어 모은다(카드 고르기는 늘 후보 평균 기준이라 섞여도 된다)
  const bool end_table = opt.vs_end || old.find("\"baseline\": \"end\"") != std::string::npos;
  const bool use_end = opt.vs_end && !opt.picks;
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
  for (int g = 0; g < opt.games; ++g) {
    const uint64_t seed = mix(opt.seed * 2147483647ull + games + g);
    const uint64_t h = mix(seed);
    const std::string& d0 = pool[h % pool.size()];
    const std::string& d1 = pool[(h >> 32) % pool.size()];
    if (std::getenv("WX_BRANCH_DEBUG")) {
      std::printf("  판 %d: 시드 %llu, %s 대 %s\n", g, static_cast<unsigned long long>(seed), d0.c_str(), d1.c_str());
      std::fflush(stdout);
    }
    std::vector<wxaimatch::Branch::Point> pts;
    wxaimatch::Branch base;
    base.points = &pts;
    base.picks = opt.picks;
    wxaimatch::Summary sum;
    std::string why;
    if (!wxaimatch::play(seed, d0, d1, true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &base)) {
      ++failed;
      continue;
    }
    std::vector<size_t> cand;
    for (size_t i = 0; i < pts.size(); ++i) {
      const auto& p = pts[i];
      // --picks: AI가 고르지 않은 배우는 카드가 있는 카드 고르기만. 아니면 후보 2개 이상의 행동 선택만
      if (!opt.picks ? p.type == WX_REQ_SELECT_ACTION && p.kinds.size() >= 2
                     : p.type == WX_REQ_SELECT_CARDS && !p.answer.empty() && p.answer.size() < p.handles.size())
        // --vs-end: 끝내기(안 하기) 선택지가 있는 지점만
        if (!use_end || std::find(p.kinds.begin(), p.kinds.end(), static_cast<uint8_t>(WX_ACT_END)) != p.kinds.end())
          cand.push_back(i);
    }
    if (cand.empty()) continue;
    uint64_t r = mix(h ^ 0x5bd1e995);
    const size_t pi = cand[r % cand.size()];
    const auto& pt = pts[pi];
    // 같은 턴에 같은 자리가 마지막으로 고른 행동(끝 제외). Brain의 「직전 행동」과 같다
    uint32_t prev_cid = 0, prev_kind = 0;
    for (size_t j = pi; !opt.picks && j-- > 0 && pts[j].turn == pt.turn;) {
      const auto& pj = pts[j];
      if (pj.type != WX_REQ_SELECT_ACTION || pj.seat != pt.seat || pj.chosen >= pj.kinds.size() || pj.kinds[pj.chosen] == WX_ACT_END || !pj.cids[pj.chosen]) continue;
      prev_cid = pj.cids[pj.chosen];
      prev_kind = pj.kinds[pj.chosen];
      break;
    }
    ++points_seen;
    // 갈라 볼 후보: 고른 것 + 나머지(많으면 무작위로). 카드 고르기는 AI가 고른 카드 중 하나(swap_out)를 고르지 않은 카드로 바꾼 답
    std::vector<uint32_t> alts;
    size_t swap_out = 0;
    if (opt.picks) {
      r = mix(r);
      swap_out = r % pt.answer.size();
    }
    const uint32_t chosen_opt = !opt.picks ? pt.chosen
                                           : static_cast<uint32_t>(std::find(pt.handles.begin(), pt.handles.end(), pt.answer[swap_out]) -
                                                                   pt.handles.begin());
    for (uint32_t i = 0; i < pt.kinds.size(); ++i) {
      if (i == chosen_opt) continue;
      if (opt.picks && (!pt.kinds[i] || std::find(pt.answer.begin(), pt.answer.end(), pt.handles[i]) != pt.answer.end())) continue;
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
    if (use_end && std::find(alts.begin(), alts.end(), end_opt) == alts.end()) {
      if (alts.size() >= kMaxAlts) alts.back() = end_opt;
      else alts.push_back(end_opt);
    }
    std::vector<std::pair<uint32_t, double>> q;
    for (uint32_t a : alts) {
      wxaimatch::Branch br;
      br.at = pt.index;
      br.pick = a;
      br.picks = opt.picks;
      if (opt.picks) {
        br.pick_answer = pt.answer;
        br.pick_answer[swap_out] = pt.handles[a];
      }
      br.horizon = opt.horizon;
      wxaimatch::Summary s2;
      std::string w2;
      ++branches;
      if (std::getenv("WX_BRANCH_DEBUG")) {
        std::printf("  갈래 %u(결정 %d)…\n", a, pt.index);
        std::fflush(stdout);
      }
      const bool ok = wxaimatch::play(seed, d0, d1, true, 0, w2, s2, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &br);
      if (br.rejected) {
        ++rejected;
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
    if (q.size() < 2) continue;
    {
      // 모든 갈래가 같으면(이미 진 판의 방어 창 등) 정보가 없다
      double lo = 2, hi = -1;
      for (const auto& e : q) {
        lo = std::min(lo, e.second);
        hi = std::max(hi, e.second);
      }
      if (hi - lo < 1e-9) {
        ++flat;
        continue;
      }
    }
    double mean = 0, best = -1, chosen_q = -1;
    for (const auto& [a, v] : q) {
      mean += v;
      best = std::max(best, v);
      if (a == chosen_opt) chosen_q = v;
    }
    mean /= q.size();
    if (use_end) {  // 기준 = 끝내기 갈래
      const auto e = std::find_if(q.begin(), q.end(), [&](const auto& x) { return x.first == end_opt; });
      if (e == q.end()) continue;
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
    }
    if ((g + 1) % 1000 == 0) save_cells(cells, games + trained, kShrink, out, kNote, &combos, end_table);  // 중간 저장(오래 돌다 죽어도 남게)
  }
  games += trained;
  save_cells(cells, games, kShrink, out, kNote, &combos, end_table);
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
    if ((std::get<1>(k) >= 32) == opt.picks)  // 이번에 갈라 본 쪽(행동 또는 카드 고르기)만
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
  return trained;
}

int run(const Options& opt) {
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/value.json" : opt.out;
  const std::string rep = opt.report.empty() ? wxtest::data_dir() + "/ai/reports/value.md" : opt.report;
  const std::vector<std::string> pool = wxaimatch::deck_pool(opt.pool, opt.pool.empty());  // --built: 시험 덱 뺀 구축덱
  if (pool.empty()) {
    std::printf("FAIL value: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  Model m;
  m.w.assign(wxai_features(nullptr, nullptr, 0), 0.0);
  load(m, read_file(out));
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
  for (int i = 0; i < opt.holdout; ++i) {
    std::vector<State> st[2];
    int winner = 0;
    if (!play_game(mix(opt.seed * 7919 + 900000000ull + i), pool, st, winner)) {
      ++failed;
      continue;
    }
    for (int p = 0; p < 2; ++p)
      for (auto& s : st[p]) holdout.push_back({std::move(s.x), p == winner ? 1.0f : 0.0f, s.turn});
  }
  const Metrics before = evaluate(m, holdout);
  std::printf("검증 %zu상태: 학습 전 로그 손실 %.4f, 정확도 %.1f%%\n", holdout.size(), before.logloss, before.acc * 100);
  std::fflush(stdout);

  int trained = 0;
  for (int g = 0; g < opt.games; ++g) {
    std::vector<State> st[2];
    int winner = 0;
    if (!play_game(mix(opt.seed * 104729 + m.games + g), pool, st, winner)) {
      ++failed;
      continue;
    }
    for (int p = 0; p < 2; ++p) td_update(m, st[p], p == winner ? 1.0 : 0.0, opt.lambda, opt.alpha);
    ++trained;
    if ((g + 1) % 200 == 0) {
      const Metrics now = evaluate(m, holdout);
      std::printf("  %d판: 검증 로그 손실 %.4f, 정확도 %.1f%%\n", g + 1, now.logloss, now.acc * 100);
      std::fflush(stdout);
    }
  }
  m.games += trained;
  save(m, out, opt.lambda);

  const Metrics after = evaluate(m, holdout);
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
  const std::vector<std::string> pool = wxaimatch::deck_pool(opt.pool, opt.pool.empty());
  if (pool.empty()) return 0;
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
  for (int g = 0; g < opt.games; ++g) {
    std::vector<State> st[2];
    int winner = 0;
    if (!play_game(mix(opt.seed * 31337 + g), pool, st, winner)) continue;
    ++played;
    for (int p = 0; p < 2; ++p) {
      if (st[p].empty()) continue;
      const auto& x = st[p].back().x;
      for (size_t i = 0; i < n; ++i) end_sum[p == winner][i] += x[i];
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
  return played;
}

}  // namespace wxvalue
