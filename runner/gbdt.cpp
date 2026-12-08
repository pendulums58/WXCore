#include "gbdt.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <map>
#include <sstream>

#include "fuzz.h"
#include "job.h"

namespace wxgbdt {

namespace {

uint64_t mix(uint64_t z) {
  z += 0x9E3779B97F4A7C15ull;
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
  return z ^ (z >> 31);
}

std::string read_file(const std::string& path) {
  std::ifstream f(path, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

// 기록(runner/value.cpp SampleWriter와 같은 형식)
struct Data {
  std::string head;  // 머리 바이트(파일끼리 같아야 한다)
  size_t nx = 0, no = 0;
  std::vector<std::string> names;
  std::vector<float> x;         // 줄 × (nx + no)
  std::vector<float> y;
  std::vector<uint8_t> chosen;
  std::vector<uint32_t> point;  // 줄의 지점 번호(같은 갈라 보기 지점의 후보끼리 같다)
  uint32_t points = 0;
  size_t dim() const { return nx + no; }
  size_t rows() const { return y.size(); }
};

bool load(const std::string& path, Data& d, std::string& why) {
  const std::string t = read_file(path);
  if (t.size() < 16 || t.compare(0, 4, "WXS1") != 0) {
    why = path + ": 기록 파일이 아님";
    return false;
  }
  uint32_t h[3];
  std::memcpy(h, t.data() + 4, 12);
  const size_t hs = 16 + h[2];
  if (t.size() < hs) {
    why = path + ": 머리가 잘림";
    return false;
  }
  if (d.head.empty()) {
    d.head = t.substr(0, hs);
    d.nx = h[0];
    d.no = h[1];
    std::istringstream ns(t.substr(16, h[2]));
    for (std::string n; std::getline(ns, n);) d.names.push_back(n);
    if (d.names.size() != d.dim()) {
      why = path + ": 특징 이름 수가 다름";
      return false;
    }
  } else if (t.compare(0, hs, d.head) != 0) {
    why = path + ": 다른 파일과 머리(특징)가 다름";
    return false;
  }
  const size_t F = d.dim(), row = 8 + 1 + 4 + 4 * F;
  uint64_t last = 0;
  bool first = true;
  for (size_t at = hs; at + row <= t.size(); at += row) {
    uint64_t g;
    std::memcpy(&g, t.data() + at, 8);
    float yy;
    std::memcpy(&yy, t.data() + at + 9, 4);
    if (static_cast<uint8_t>(t[at + 8]) > 1 || !std::isfinite(yy)) {
      why = path + ": " + std::to_string((at - hs) / row) + "번째 줄이 깨짐(줄 경계가 밀린 듯)";
      return false;
    }
    if (first || g != last) ++d.points;  // 지점은 같은 묶음이 이어진 줄들
    first = false;
    last = g;
    d.chosen.push_back(static_cast<uint8_t>(t[at + 8]));
    float y;
    std::memcpy(&y, t.data() + at + 9, 4);
    d.y.push_back(y);
    const size_t base = d.x.size();
    d.x.resize(base + F);
    std::memcpy(d.x.data() + base, t.data() + at + 13, 4 * F);
    d.point.push_back(d.points - 1);
  }
  return true;
}

struct Node {
  int32_t f = -1;
  uint8_t bin = 0;
  float t = 0;
  int32_t l = 0, r = 0;
  float v = 0;
};

}  // namespace

int run_fit(const Options& opt) {
  const auto started = std::chrono::steady_clock::now();
  const std::string out = opt.out.empty() ? wxtest::data_dir() + "/ai/data/action_model.json" : opt.out;
  const std::string rep = opt.report.empty() ? wxtest::data_dir() + "/ai/reports/action_model.md" : opt.report;
  Data d;
  for (const auto& in : opt.inputs) {
    std::string why;
    if (!load(in, d, why)) {
      std::printf("FAIL fit-model: %s\n", why.c_str());
      return 0;
    }
  }
  const size_t N = d.rows(), F = d.dim();
  if (N < static_cast<size_t>(4 * opt.min_leaf)) {
    std::printf("FAIL fit-model: 후보가 너무 적음(%zu줄)\n", N);
    return 0;
  }
  // 지점 단위로 검증을 떼어 둔다
  std::vector<uint8_t> is_val(N);
  for (size_t i = 0; i < N; ++i) is_val[i] = mix(d.point[i] * 2654435761ull + 17) % static_cast<uint64_t>(opt.holdout) == 0;
  std::vector<uint32_t> train, val;
  for (uint32_t i = 0; i < N; ++i) (is_val[i] ? val : train).push_back(i);
  if (train.empty() || val.empty()) {
    std::printf("FAIL fit-model: 학습·검증으로 나눌 지점이 모자람\n");
    return 0;
  }
  // 특징마다 구간 경계(학습 줄에서 최대 20만 개를 골라 분위수). 값 종류가 적으면 값 그대로
  const int B = std::clamp(opt.bins, 2, 255);
  std::vector<std::vector<float>> cuts(F);
  {
    const size_t stride = std::max<size_t>(1, train.size() / 200000);
    std::vector<float> v;
    for (size_t f = 0; f < F; ++f) {
      v.clear();
      for (size_t k = 0; k < train.size(); k += stride) v.push_back(d.x[train[k] * F + f]);
      std::sort(v.begin(), v.end());
      std::vector<float> u = v;
      u.erase(std::unique(u.begin(), u.end()), u.end());
      auto& c = cuts[f];
      if (u.size() <= static_cast<size_t>(B)) {
        c.assign(u.begin(), u.end());
        if (!c.empty()) c.pop_back();  // 가장 큰 값은 오른쪽
      } else {
        for (int j = 1; j < B; ++j) c.push_back(v[v.size() * static_cast<size_t>(j) / static_cast<size_t>(B)]);
        c.erase(std::unique(c.begin(), c.end()), c.end());
        if (!c.empty() && c.back() >= u.back()) c.pop_back();
      }
    }
  }
  std::vector<uint8_t> bx(N * F);
  for (size_t i = 0; i < N; ++i)
    for (size_t f = 0; f < F; ++f) {
      const auto& c = cuts[f];
      bx[i * F + f] = static_cast<uint8_t>(std::lower_bound(c.begin(), c.end(), d.x[i * F + f]) - c.begin());
    }
  // 상수: 학습 줄 평균(지점 안에서 가운데로 맞춘 이득이라 거의 0)
  double base = 0;
  for (uint32_t i : train) base += d.y[i];
  base /= static_cast<double>(train.size());
  std::vector<double> pred(N, base);
  auto mse = [&](const std::vector<uint32_t>& rows) {
    double s = 0;
    for (uint32_t i : rows) s += (d.y[i] - pred[i]) * (d.y[i] - pred[i]);
    return s / static_cast<double>(rows.size());
  };
  const double val0 = mse(val);
  std::vector<std::vector<Node>> trees;
  std::vector<double> importance(F, 0);
  double best_val = val0;
  size_t best_n = 0;
  int since = 0;
  const double lam = opt.lambda;
  std::vector<double> hg(F * 256);
  std::vector<uint32_t> hc(F * 256);
  for (int t = 0; t < opt.trees; ++t) {
    std::vector<Node> nodes(1);
    std::vector<std::pair<int32_t, std::vector<uint32_t>>> level{{0, train}}, next;
    std::vector<double> gain_add(F, 0);
    for (int depth = 0; depth <= opt.depth && !level.empty(); ++depth) {
      next.clear();
      for (auto& [ni, rows] : level) {
        double G = 0;
        for (uint32_t i : rows) G += d.y[i] - pred[i];
        const double H = static_cast<double>(rows.size());
        nodes[static_cast<size_t>(ni)].v = static_cast<float>(opt.lr * G / (H + lam));
        if (depth == opt.depth || rows.size() < static_cast<size_t>(2 * opt.min_leaf)) continue;
        std::fill(hg.begin(), hg.end(), 0.0);
        std::fill(hc.begin(), hc.end(), 0u);
        for (uint32_t i : rows) {
          const double g = d.y[i] - pred[i];
          const uint8_t* b = &bx[static_cast<size_t>(i) * F];
          for (size_t f = 0; f < F; ++f) {
            hg[f * 256 + b[f]] += g;
            ++hc[f * 256 + b[f]];
          }
        }
        const double parent = G * G / (H + lam);
        double best = 1e-12;
        int32_t bf = -1;
        uint8_t bb = 0;
        for (size_t f = 0; f < F; ++f) {
          double gl = 0, hl = 0;
          for (size_t b = 0; b < cuts[f].size(); ++b) {
            gl += hg[f * 256 + b];
            hl += hc[f * 256 + b];
            const double hr = H - hl;
            if (hl < opt.min_leaf) continue;
            if (hr < opt.min_leaf) break;
            const double gr = G - gl;
            const double gain = gl * gl / (hl + lam) + gr * gr / (hr + lam) - parent;
            if (gain > best) {
              best = gain;
              bf = static_cast<int32_t>(f);
              bb = static_cast<uint8_t>(b);
            }
          }
        }
        if (bf < 0) continue;
        gain_add[static_cast<size_t>(bf)] += best;
        Node& n = nodes[static_cast<size_t>(ni)];
        n.f = bf;
        n.bin = bb;
        n.t = cuts[static_cast<size_t>(bf)][bb];
        n.l = static_cast<int32_t>(nodes.size());
        n.r = n.l + 1;
        const int32_t l = n.l, r = n.r;
        nodes.resize(nodes.size() + 2);
        std::vector<uint32_t> lr[2];
        for (uint32_t i : rows) lr[bx[static_cast<size_t>(i) * F + static_cast<size_t>(bf)] <= bb ? 0 : 1].push_back(i);
        next.emplace_back(l, std::move(lr[0]));
        next.emplace_back(r, std::move(lr[1]));
      }
      level.swap(next);
    }
    // 예측 갱신(학습·검증 모두 구간으로 나무를 탄다)
    for (size_t i = 0; i < N; ++i) {
      int32_t k = 0;
      while (nodes[static_cast<size_t>(k)].f >= 0) {
        const Node& n = nodes[static_cast<size_t>(k)];
        k = bx[i * F + static_cast<size_t>(n.f)] <= n.bin ? n.l : n.r;
      }
      pred[i] += nodes[static_cast<size_t>(k)].v;
    }
    trees.push_back(std::move(nodes));
    for (size_t f = 0; f < F; ++f) importance[f] += gain_add[f];
    const double v = mse(val);
    if (v < best_val - 1e-12) {
      best_val = v;
      best_n = trees.size();
      since = 0;
    } else if (++since >= opt.patience) {
      break;
    }
    wxjob::emit(wxjob::Out("progress").str("stage", "나무").num("done", t + 1).num("total", opt.trees));
    wxjob::emit(wxjob::Out("metric").num("trees", t + 1).num("mse", v));
    if ((t + 1) % 25 == 0) {
      std::printf("  나무 %d: 검증 오차 %.6g(처음 %.6g)\n", t + 1, v, val0);
      std::fflush(stdout);
    }
  }
  // 검증이 가장 좋았던 나무 수까지만
  const size_t grown = trees.size();
  trees.resize(best_n);
  if (trees.empty()) {
    std::printf("FAIL fit-model: 검증 오차를 줄이는 나무가 없음(후보 %zu줄)\n", N);
    return 0;
  }
  std::fill(pred.begin(), pred.end(), base);
  for (const auto& nodes : trees)
    for (size_t i = 0; i < N; ++i) {
      int32_t k = 0;
      while (nodes[static_cast<size_t>(k)].f >= 0) {
        const Node& n = nodes[static_cast<size_t>(k)];
        k = bx[i * F + static_cast<size_t>(n.f)] <= n.bin ? n.l : n.r;
      }
      pred[i] += nodes[static_cast<size_t>(k)].v;
    }
  // 검증 지점별: 모델이 1등으로 본 후보 / AI가 고른 후보 / 가장 좋은 후보의 이득. 행동 고르기·카드 고르기 따로
  struct Agg {
    int points = 0, same = 0;
    double model = 0, chosen = 0, best = 0;
  };
  Agg agg[2];
  const size_t pick_col = d.nx;  // 선택지 특징 0번 = is_pick
  for (size_t a = 0; a < val.size();) {
    size_t b = a;
    while (b < val.size() && d.point[val[b]] == d.point[val[a]]) ++b;
    if (b - a >= 2) {
      uint32_t mi = val[a], ci = UINT32_MAX;
      double best = -1e18;
      for (size_t k = a; k < b; ++k) {
        const uint32_t i = val[k];
        if (pred[i] > pred[mi]) mi = i;
        if (d.chosen[i]) ci = i;
        best = std::max(best, static_cast<double>(d.y[i]));
      }
      if (ci != UINT32_MAX) {
        Agg& g = agg[d.x[static_cast<size_t>(val[a]) * F + pick_col] > 0.5f ? 1 : 0];
        ++g.points;
        g.same += mi == ci;
        g.model += d.y[mi];
        g.chosen += d.y[ci];
        g.best += best;
      }
    }
    a = b;
  }
  // 모델 파일
  {
    if (std::filesystem::path(out).has_parent_path()) std::filesystem::create_directories(std::filesystem::path(out).parent_path());
    std::ofstream f(out, std::ios::binary);
    f << "{\n  \"format\": \"wx-gbdt-1\",\n  \"note\": \"행동 이득 모델(ai-design 3-6). wx_runner --fit-model\",\n";
    f << "  \"rows\": " << N << ", \"points\": " << d.points << ", \"val_mse\": " << best_val << ", \"val_mse0\": " << val0 << ",\n";
    f << "  \"nx\": " << d.nx << ",\n  \"names\": [";
    for (size_t i = 0; i < F; ++i) f << (i ? ", " : "") << '"' << d.names[i] << '"';
    char buf[64];
    std::snprintf(buf, sizeof buf, "%.9g", base);
    f << "],\n  \"base\": " << buf << ",\n  \"trees\": [";
    for (size_t t = 0; t < trees.size(); ++t) {
      f << (t ? ",\n    [" : "\n    [");
      for (size_t k = 0; k < trees[t].size(); ++k) {
        const Node& n = trees[t][k];
        std::snprintf(buf, sizeof buf, "%s%d,%.9g,%d,%d,%.9g", k ? "," : "", n.f, static_cast<double>(n.t), n.l, n.r, static_cast<double>(n.v));
        f << buf;
      }
      f << "]";
    }
    f << "\n  ]\n}\n";
  }
  // 보고서
  {
    std::ofstream r(rep, std::ios::binary);
    const double secs = std::chrono::duration<double>(std::chrono::steady_clock::now() - started).count();
    r << "# 행동 이득 모델(ai-design 3-6)\n\n";
    r << "- 기록 " << opt.inputs.size() << "개 파일, 후보 " << N << "줄(지점 " << d.points << "개), 검증 " << val.size() << "줄(지점 " << opt.holdout
      << "개 중 1개)\n";
    char line[256];
    std::snprintf(line, sizeof line, "- 나무 %zu개(키운 것 %zu개), 깊이 %d, 학습률 %.3g, 잎 최소 %d줄, 리지 %.3g, %.0f초\n", trees.size(), grown, opt.depth,
                  opt.lr, opt.min_leaf, opt.lambda, secs);
    r << line;
    std::snprintf(line, sizeof line, "- 검증 오차(이득 제곱 평균): 모델 %.6g, 상수만 %.6g → %.1f%% 줄임\n\n", best_val, val0,
                  val0 > 0 ? 100 * (1 - best_val / val0) : 0.0);
    r << line;
    r << "## 검증 지점에서 고른 후보의 이득(V, 지점 후보 평균 대비)\n\n";
    r << "모델이 1등으로 본 후보를 골랐다면 / AI가 실제로 고른 후보 / 그 지점에서 가장 좋았던 후보. 모델 > AI면 모델을 얹을 값이 있다\n\n";
    r << "| 결정 | 지점 | 모델 | AI | 최선 | 모델 = AI |\n| --- | --- | --- | --- | --- | --- |\n";
    const char* kName[2] = {"행동 고르기", "카드 고르기"};
    for (int k = 0; k < 2; ++k) {
      const Agg& g = agg[k];
      if (!g.points) continue;
      std::snprintf(line, sizeof line, "| %s | %d | %+.4f | %+.4f | %+.4f | %.1f%% |\n", kName[k], g.points, g.model / g.points, g.chosen / g.points,
                    g.best / g.points, 100.0 * g.same / g.points);
      r << line;
    }
    r << "\n## 많이 쓴 특징(분할 이득 합)\n\n| 특징 | 몫 |\n| --- | --- |\n";
    double total = 0;
    for (double v : importance) total += v;
    std::vector<std::pair<double, size_t>> imp;
    for (size_t f = 0; f < F; ++f) imp.emplace_back(importance[f], f);
    std::sort(imp.rbegin(), imp.rend());
    for (size_t k = 0; k < imp.size() && k < 25 && imp[k].first > 0; ++k) {
      std::snprintf(line, sizeof line, "| %s%s | %.1f%% |\n", imp[k].second < d.nx ? "판: " : "", d.names[imp[k].second].c_str(),
                    total > 0 ? 100 * imp[k].first / total : 0.0);
      r << line;
    }
  }
  std::printf("행동 이득 모델: 후보 %zu줄(지점 %u개), 나무 %zu개, 검증 오차 %.6g(상수만 %.6g) → %s, 보고서 %s\n", N, d.points, trees.size(), best_val, val0,
              out.c_str(), rep.c_str());
  return static_cast<int>(trees.size());
}

}  // namespace wxgbdt
