#include "train.h"

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <ctime>
#include <cmath>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <map>
#include <mutex>
#include <sstream>
#include <vector>

#include "ai_match.h"
#include "card_db.h"
#include "job.h"
#include "parallel.h"
#include "wx_ai.h"

namespace wxtrain {

namespace {

using Weights = std::map<std::string, double>;

std::string read_file(const std::string& path) {
  std::ifstream f(path, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

// pos부터 숫자 하나. 없으면 false(MSVC std::regex는 긴 입력에서 스택이 넘쳐 쓰지 않는다)
bool number_at(const std::string& s, size_t pos, double& v, size_t* end = nullptr) {
  while (pos < s.size() && std::isspace(static_cast<unsigned char>(s[pos]))) ++pos;
  char* stop = nullptr;
  v = std::strtod(s.c_str() + pos, &stop);
  if (stop == s.c_str() + pos) return false;
  if (end) *end = static_cast<size_t>(stop - s.c_str());
  return true;
}

// {"…": 숫자} 꼴만 읽는다(가중치 파일은 평평하다). generation은 따로
Weights parse_flat(const std::string& text, int* generation = nullptr) {
  Weights w;
  size_t pos = 0;
  while ((pos = text.find('"', pos)) != std::string::npos) {
    const size_t close = text.find('"', pos + 1);
    if (close == std::string::npos) break;
    const std::string k = text.substr(pos + 1, close - pos - 1);
    size_t p = close + 1;
    while (p < text.size() && std::isspace(static_cast<unsigned char>(text[p]))) ++p;
    pos = close + 1;
    double v = 0;
    if (p >= text.size() || text[p] != ':' || !number_at(text, p + 1, v)) continue;
    if (k == "generation") {
      if (generation) *generation = static_cast<int>(v);
    } else {
      w[k] = v;
    }
  }
  return w;
}

std::string to_json(const Weights& w, int generation, const std::string& note) {
  std::ostringstream s;
  s << "{\n  \"generation\": " << generation << ",\n  \"note\": \"" << note << "\",\n  \"weights\": {";
  bool first = true;
  for (const auto& [k, v] : w) {
    char num[64];
    std::snprintf(num, sizeof num, "%.6g", v);
    s << (first ? "\n    " : ",\n    ") << "\"" << k << "\": " << num;
    first = false;
  }
  s << "\n  }\n}\n";
  return s.str();
}

// executor의 규칙 가산점·문턱값(s:prefer(i, "이름", 기본값), param("이름", 기본값))을 x.<이름>으로
// 「"이름", 숫자」가 바로 이어지는 곳(s:prefer(i, "이름", 기본값)·param("이름", 기본값)). 이름에 점이 있는 것만
void add_executor_params(Weights& w) {
  const std::string dir = wxtest::data_dir() + "/ai/executors";
  if (!std::filesystem::exists(dir)) return;
  for (const auto& f : std::filesystem::directory_iterator(dir)) {
    if (f.path().extension() != ".lua") continue;
    const std::string code = read_file(f.path().string());
    for (const char* call : {"prefer(", "param("}) {
      for (size_t pos = code.find(call); pos != std::string::npos; pos = code.find(call, pos + 1)) {
        const size_t open = code.find('"', pos), close = open == std::string::npos ? open : code.find('"', open + 1);
        const size_t paren = code.find(')', pos);
        if (close == std::string::npos || close > paren) continue;
        const std::string name = code.substr(open + 1, close - open - 1);
        size_t p = close + 1;
        while (p < code.size() && std::isspace(static_cast<unsigned char>(code[p]))) ++p;
        double v = 0;
        if (name.find('.') == std::string::npos || p >= code.size() || code[p] != ',' || !number_at(code, p + 1, v)) continue;
        w.emplace("x." + name, v);  // 파일에 이미 있으면 그 값
      }
    }
  }
}

// 결정론적 정규 난수(표준 분포는 구현마다 달라 쓰지 않는다)
struct Gauss {
  uint64_t s;
  uint64_t next() {
    s += 0x9E3779B97F4A7C15ull;
    uint64_t z = s;
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
    return z ^ (z >> 31);
  }
  double uniform() { return (static_cast<double>(next() >> 11) + 0.5) / 9007199254740992.0; }
  double operator()() { return std::sqrt(-2 * std::log(uniform())) * std::cos(6.283185307179586 * uniform()); }
};

double sigma_of(double v) { return 0.15 * std::fabs(v) + 0.3; }

uint64_t mix(uint64_t z) {
  z += 0x9E3779B97F4A7C15ull;
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
  return z ^ (z >> 31);
}

// a 가중치가 b 가중치를 이긴 비율. 판마다 덱 둘을 풀에서 고르고 a 자리는 번갈아(같은 시드면 같은 판)
// 진행 상황(ai/reports/progress.json). tools/train_monitor.py가 읽는다. 학습 결과와는 상관없다
struct Progress {
  std::string path;
  int first = 0, last = 0, generation = 0;
  std::string stage;
  long long done = 0, total = 0;  // 이번 세대 판 수
  long long started = 0;          // 학습을 시작한 시각(초)
  std::vector<std::pair<double, double>> pairs;
  struct Gen {
    int gen;
    double rv, rb;
    bool adopted;
    double lower;
  };
  std::vector<Gen> history;
  // 지금 두는 판(멈춘 판을 찾을 때)
  uint64_t game_seed = 0;
  std::string deck0, deck1;
  int a_seat = 0;

  // 학습 앱(--progress-json): 이번 실행 전체의 판 수·남은 시간과 지금 대전의 승률
  void emit(double rate) const {
    if (!wxjob::enabled()) return;
    const long long all = total * (last - first + 1), now = total * (generation - first) + done;
    const double elapsed = static_cast<double>(std::time(nullptr) - started);
    wxjob::emit(wxjob::Out("progress").num("gen", generation).num("first", first).num("last", last).str("stage", stage)
                    .num("done", static_cast<double>(now)).num("total", static_cast<double>(all)).num("rate", rate)
                    .num("eta", now > 0 ? elapsed / now * (all - now) : -1));
  }

  void write() const {
    if (path.empty()) return;
    std::ostringstream s;
    s << "{\"first\": " << first << ", \"last\": " << last << ", \"generation\": " << generation << ", \"stage\": \"" << stage
      << "\", \"done\": " << done << ", \"total\": " << total << ", \"started\": " << started
      << ", \"now\": " << static_cast<long long>(std::time(nullptr)) << ", \"pairs\": [";
    for (size_t i = 0; i < pairs.size(); ++i) s << (i ? ", " : "") << "[" << pairs[i].first << ", " << pairs[i].second << "]";
    s << "], \"history\": [";
    for (size_t i = 0; i < history.size(); ++i)
      s << (i ? ", " : "") << "{\"gen\": " << history[i].gen << ", \"validate\": " << history[i].rv << ", \"built\": " << history[i].rb
        << ", \"adopted\": " << (history[i].adopted ? "true" : "false") << ", \"lower\": " << history[i].lower << "}";
    s << "], \"game\": {\"seed\": " << game_seed << ", \"deck0\": \"" << deck0 << "\", \"deck1\": \"" << deck1
      << "\", \"a_seat\": " << a_seat << "}}\n";
    const std::string tmp = path + ".tmp";
    {
      std::ofstream f(tmp, std::ios::binary);
      f << s.str();
    }
    std::error_code ec;
    std::filesystem::rename(tmp, path, ec);  // 읽는 쪽이 반쯤 쓴 파일을 보지 않게
  }
};

Progress g_progress;

// 승률과 표준오차(자리 바꾼 쌍 단위)
struct Rate {
  double rate = 0.5, se = 0.5;
  double lower(double z) const { return rate - z * se; }
};

// a 가중치가 b 가중치를 이긴 비율. 자리 바꿔 두 번 두기: 같은 시드(같은 덱 조합·셔플·선공)로 a가 P1인 판과 P2인 판을 둔다.
// 덱 유불리·선후공·뽑기 운이 쌍 안에서 상쇄되고, 가중치 차이가 결과를 바꾼 쌍만 남는다(사용자 지적 2026-12-03)
Rate match(const Weights& a, const Weights& b, int games, uint64_t seed0, const std::vector<std::string>& pool, int* failed) {
  const std::string ja = to_json(a, 0, ""), jb = to_json(b, 0, "");
  // 판은 여러 스레드로 두고(--threads), 합계는 판 번호 순서대로 낸다(스레드 수와 상관없이 같은 결과)
  std::vector<int> result(static_cast<size_t>(games), -1);  // a의 승수, 실패면 -1
  std::mutex mu;
  int live_wins = 0, live_played = 0;
  wxpar::run(games, [&](int i) {
    const uint64_t seed = seed0 + static_cast<uint64_t>(i / 2);
    const uint64_t h = mix(seed);
    const std::string& d0 = pool[h % pool.size()];
    const std::string& d1 = pool[(h >> 32) % pool.size()];
    const int a_seat = i % 2;
    std::string sw[2];
    sw[a_seat] = ja;
    sw[1 - a_seat] = jb;
    wxaimatch::Summary sum;
    std::string why;
    {  // 판마다 지금 두는 판을 남긴다(판 하나가 끝나지 않으면 어느 판인지 알 수 있게. 여러 스레드면 마지막으로 시작한 판)
      std::lock_guard<std::mutex> l(mu);
      g_progress.game_seed = seed;
      g_progress.deck0 = d0;
      g_progress.deck1 = d1;
      g_progress.a_seat = a_seat;
      g_progress.write();
    }
    const bool ok = wxaimatch::play(seed, d0, d1, true, a_seat, why, sum, nullptr, wxaimatch::Exec::On, sw);
    std::lock_guard<std::mutex> l(mu);
    result[static_cast<size_t>(i)] = ok ? sum.ai_wins : -1;
    if (ok) live_wins += sum.ai_wins, ++live_played;
    ++g_progress.done;
    g_progress.emit(live_played ? static_cast<double>(live_wins) / live_played : 0.5);
  });
  int wins = 0, played = 0;
  std::vector<double> pair_scores;  // 쌍마다 a의 승수 / 2
  int pair_wins = 0, pair_played = 0;
  for (int i = 0; i < games; ++i) {
    if (i % 2 == 0) pair_wins = pair_played = 0;
    const int w = result[static_cast<size_t>(i)];
    if (w >= 0) {
      ++played;
      wins += w;
      ++pair_played;
      pair_wins += w;
    } else if (failed) {
      ++*failed;
    }
    if (i % 2 == 1 && pair_played == 2) pair_scores.push_back(pair_wins / 2.0);  // 두 판 다 끝난 쌍만
  }
  Rate r;
  r.rate = played ? static_cast<double>(wins) / played : 0.5;
  if (pair_scores.size() >= 2) {
    double mean = 0, var = 0;
    for (double x : pair_scores) mean += x;
    mean /= pair_scores.size();
    for (double x : pair_scores) var += (x - mean) * (x - mean);
    var /= pair_scores.size() - 1;
    r.se = std::sqrt(var / pair_scores.size());
  }
  return r;
}

}  // namespace

int run(const Options& opt) {
  const std::string path = opt.weights.empty() ? wxtest::data_dir() + "/ai/data/weights.json" : opt.weights;
  const std::string rdir = opt.reports.empty() ? wxtest::data_dir() + "/ai/reports" : opt.reports;
  std::filesystem::create_directories(rdir);
  const std::vector<std::string> pool = opt.deck_list.empty() ? wxaimatch::deck_pool(opt.pool, false) : wxaimatch::deck_list(opt.deck_list);
  const std::vector<std::string> built = wxaimatch::deck_pool("", true);
  const std::string pool_name = opt.deck_list.empty() ? "`" + opt.pool + "*`" : "목록";
  if (pool.empty()) {
    std::printf("FAIL train: 덱 풀(%s)이 비었음\n", opt.deck_list.empty() ? opt.pool.c_str() : opt.deck_list.c_str());
    return 0;
  }
  // 챔피언: 기본값 위에 파일 값, 거기에 executor 규칙 가산점
  std::vector<char> buf(wxai_default_weights(nullptr, 0) + 1);
  wxai_default_weights(buf.data(), buf.size());
  Weights champ = parse_flat(buf.data());
  int generation = 0;
  for (const auto& [k, v] : parse_flat(read_file(path), &generation)) champ[k] = v;
  add_executor_params(champ);

  int adopted = 0;
  g_progress = Progress{};
  g_progress.path = rdir + "/progress.json";
  g_progress.first = generation + 1;
  g_progress.last = generation + opt.generations;
  g_progress.started = static_cast<long long>(std::time(nullptr));
  for (int g = 0; g < opt.generations; ++g) {
    const int gen = generation + 1;
    g_progress.generation = gen;
    g_progress.done = 0;
    g_progress.total = 2LL * opt.pairs * opt.games + opt.validate + (built.empty() ? 0 : opt.validate / 2);
    g_progress.pairs.clear();
    const uint64_t gseed = mix(opt.seed * 1000003 + static_cast<uint64_t>(gen)) % 1000000000;
    Gauss rng{gseed};
    std::vector<std::string> keys;
    for (const auto& [k, v] : champ) keys.push_back(k);
    // ± 쌍 후보를 같은 시드 묶음으로 챔피언과 붙인다
    std::vector<Weights> eps(static_cast<size_t>(opt.pairs));
    std::vector<std::pair<double, double>> rates;
    int failed = 0;
    for (int p = 0; p < opt.pairs; ++p) {
      g_progress.stage = "후보 쌍 " + std::to_string(p + 1) + "/" + std::to_string(opt.pairs);
      g_progress.write();
      Weights plus = champ, minus = champ;
      for (const auto& k : keys) {
        const double e = rng();
        eps[p][k] = e;
        plus[k] += sigma_of(champ[k]) * e;
        minus[k] -= sigma_of(champ[k]) * e;
      }
      const uint64_t s0 = gseed * 7 + 1000000;  // 후보끼리 같은 시드(운의 차이를 줄인다)
      const double rp = match(plus, champ, opt.games, s0, pool, &failed).rate;
      const double rm = match(minus, champ, opt.games, s0, pool, &failed).rate;
      rates.emplace_back(rp, rm);
      g_progress.pairs.emplace_back(rp, rm);
      if (!opt.quiet) std::printf("  세대 %d 후보 쌍 %d: + %.1f%%  - %.1f%%\n", gen, p + 1, rp * 100, rm * 100), std::fflush(stdout);
      wxjob::emit(wxjob::Out("pair").num("gen", gen).num("pair", p + 1).num("plus", rp).num("minus", rm));
    }
    // 승률 차 방향으로 옮긴다(± 쌍의 차가 10%면 σ의 절반만큼). 한 세대에 σ보다 많이 옮기지 않는다
    Weights next = champ;
    for (const auto& k : keys) {
      double step = 0;
      for (int p = 0; p < opt.pairs; ++p) step += (rates[p].first - rates[p].second) / 0.1 * 0.5 * eps[p][k];
      step = std::clamp(step / opt.pairs, -1.0, 1.0) * sigma_of(champ[k]);
      next[k] += step;
    }
    // 검증: 처음 보는 시드로 새 챔피언 대 옛 챔피언(학습 덱 풀), 구축덱 풀은 참고
    g_progress.stage = "검증";
    g_progress.write();
    {  // 검증하는 새 챔피언(멈춘 판을 다시 돌릴 때 쓴다)
      std::ofstream cand(rdir + "/gen-" + std::to_string(gen) + "-next.json", std::ios::binary);
      cand << to_json(next, gen, "세대 " + std::to_string(gen) + " 검증 후보");
    }
    const uint64_t vseed = gseed * 13 + 5000000;
    const Rate v = match(next, champ, opt.validate, vseed, pool, &failed);
    const double rv = v.rate;
    const double rb = built.empty() ? 0.5 : match(next, champ, opt.validate / 2, vseed + 7777777, built, &failed).rate;
    // 채택: 승률의 신뢰 하한(rate − z·표준오차)이 50%를 넘을 때. 고정 52%보다 판수·잡음 크기를 반영한다
    const bool ok = v.lower(opt.adopt_z) > 0.5;
    // 보고서
    std::vector<std::pair<double, std::string>> moved;
    for (const auto& k : keys)
      if (std::fabs(next[k] - champ[k]) > 1e-9) moved.emplace_back(std::fabs(next[k] - champ[k]) / sigma_of(champ[k]), k);
    std::sort(moved.rbegin(), moved.rend());
    std::ofstream rep(rdir + "/gen-" + std::to_string(gen) + ".md", std::ios::binary);
    rep << "# 학습 세대 " << gen << "\n\n";
    rep << "- 덱 풀: " << pool_name << " " << pool.size() << "개, 후보 쌍 " << opt.pairs << "개 × 챔피언과 " << opt.games
        << "판, 실패 " << failed << "판\n";
    rep << "- 검증(새 대 옛, 처음 보는 시드): 학습 덱 풀 " << opt.validate << "판 **" << std::lround(rv * 1000) / 10.0
        << "%**, 구축덱 풀 " << opt.validate / 2 << "판 " << std::lround(rb * 1000) / 10.0 << "%\n";
    rep << "- 신뢰 하한(승률 − " << opt.adopt_z << "×표준오차, 자리 바꾼 쌍 단위): " << std::lround(v.lower(opt.adopt_z) * 1000) / 10.0
        << "%\n";
    rep << "- 결과: " << (ok ? "**채택**" : "채택 안 함(신뢰 하한이 50% 이하)") << "\n\n";
    rep << "## 후보 쌍 승률(챔피언 상대)\n\n| 쌍 | + | − |\n| --- | --- | --- |\n";
    for (int p = 0; p < opt.pairs; ++p)
      rep << "| " << p + 1 << " | " << std::lround(rates[p].first * 1000) / 10.0 << "% | " << std::lround(rates[p].second * 1000) / 10.0
          << "% |\n";
    rep << "\n## 많이 움직인 값(σ 대비)\n\n| 이름 | 전 | 후 |\n| --- | --- | --- |\n";
    for (size_t i = 0; i < moved.size() && i < 15; ++i) {
      const std::string& k = moved[i].second;
      char a[32], b[32];
      std::snprintf(a, sizeof a, "%.3g", champ[k]);
      std::snprintf(b, sizeof b, "%.3g", next[k]);
      rep << "| " << k << " | " << a << " | " << b << " |\n";
    }
    std::printf("세대 %d: 검증 %.1f%% ±%.1f (하한 %.1f%%, 구축덱 %.1f%%) %s\n", gen, rv * 100, v.se * 100,
                v.lower(opt.adopt_z) * 100, rb * 100, ok ? "채택" : "채택 안 함");
    std::fflush(stdout);
    generation = gen;
    g_progress.history.push_back({gen, rv, rb, ok, v.lower(opt.adopt_z)});
    wxjob::emit(wxjob::Out("gen").num("gen", gen).num("validate", rv).num("built", rb).num("lower", v.lower(opt.adopt_z)).num("adopted", ok));
    g_progress.stage = gen == g_progress.last ? "끝" : "다음 세대";
    g_progress.write();
    if (ok) {
      champ = next;
      ++adopted;
    }
    // 세대마다 저장(멈췄다 이어 하기). 채택 안 했어도 세대 번호는 오른다
    std::ofstream out(path, std::ios::binary);
    out << to_json(champ, generation, "학습(wx_runner --train) 세대 " + std::to_string(generation) + ". 기본값은 ai/src/ai_weights.h");
  }
  return adopted;
}

}  // namespace wxtrain
