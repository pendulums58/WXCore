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
#include <sstream>
#include <vector>

#include "ai_match.h"
#include "card_db.h"
#include "wx_ai.h"

namespace wxvalue {

namespace {

struct State {
  std::vector<float> x;
  int turn = 0;
};

struct Sample {
  std::vector<float> x;
  float z;  // 그 자리가 이겼나
  int turn;
};

struct Model {
  std::vector<double> w;
  double b = 0;
  long long games = 0;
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

int run(const Options& opt) {
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/value.json" : opt.out;
  const std::string rep = opt.report.empty() ? wxtest::data_dir() + "/ai/reports/value.md" : opt.report;
  const std::vector<std::string> pool = wxaimatch::deck_pool(opt.pool, false);
  if (pool.empty()) {
    std::printf("FAIL value: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  Model m;
  m.w.assign(wxai_features(nullptr, nullptr, 0), 0.0);
  load(m, read_file(out));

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

}  // namespace wxvalue
