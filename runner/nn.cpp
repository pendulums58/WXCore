#include "nn.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <functional>
#include <iterator>
#include <vector>

#include "ai_match.h"
#include "fuzz.h"
#include "job.h"
#include "parallel.h"
#include "test.h"
#include "wx_ai.h"

namespace wxnn {

namespace {

constexpr uint32_t kGameTag = 0x454D4147;  // "GAME"

uint64_t mix(uint64_t z) {
  z += 0x9E3779B97F4A7C15ull;
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
  return z ^ (z >> 31);
}

// float → IEEE 반정밀도(가장 가까운 값, 넘치면 ±무한)
uint16_t to_half(float v) {
  uint32_t x;
  std::memcpy(&x, &v, 4);
  const uint32_t sign = (x >> 16) & 0x8000;
  const int exp = static_cast<int>((x >> 23) & 0xFF) - 127 + 15;
  uint32_t man = x & 0x7FFFFF;
  if (((x >> 23) & 0xFF) == 0xFF) return static_cast<uint16_t>(sign | 0x7C00 | (man ? 0x200 : 0));
  if (exp >= 31) return static_cast<uint16_t>(sign | 0x7C00);
  if (exp <= 0) {
    if (exp < -10) return static_cast<uint16_t>(sign);
    man |= 0x800000;
    const int shift = 14 - exp;
    uint32_t h = man >> shift;
    if ((man >> (shift - 1)) & 1) ++h;
    return static_cast<uint16_t>(sign | h);
  }
  uint32_t h = static_cast<uint32_t>(exp) << 10 | man >> 13;
  if (man & 0x1000) ++h;  // 반올림(넘치면 지수로 올라간다)
  return static_cast<uint16_t>(sign | h);
}

struct Buf {
  std::vector<uint8_t> b;
  void put(const void* p, size_t n) {
    const auto* c = static_cast<const uint8_t*>(p);
    b.insert(b.end(), c, c + n);
  }
  template <class T>
  void put(T v) {
    put(&v, sizeof v);
  }
};

struct Decision {
  uint8_t seat = 0, type = 0;
  uint16_t lo = 0, hi = 0;
  std::vector<wxai_token> toks;
  uint16_t C = 0;
  std::vector<uint16_t> picks;
  std::vector<float> steps;  // 차례별 log 확률(신경망의 답일 때만)
  float value = 0;
  uint8_t by_nn = 0, stopped = 0;
};

void encode(const Decision& d, Buf& o) {
  const uint16_t T = static_cast<uint16_t>(d.toks.size());
  o.put(d.seat);
  o.put(d.type);
  o.put(d.lo);
  o.put(d.hi);
  o.put(T);
  o.put(d.C);
  o.put(static_cast<uint16_t>(d.picks.size()));
  for (uint16_t p : d.picks) o.put(p);
  o.put(d.by_nn);
  o.put(d.stopped);
  o.put(d.value);
  o.put(static_cast<uint8_t>(d.steps.size()));
  for (float x : d.steps) o.put(x);
  for (const auto& t : d.toks) o.put(t.type);
  for (const auto& t : d.toks) o.put(t.cid);
  for (const auto& t : d.toks) o.put(t.desc);
  for (const auto& t : d.toks) o.put(t.aux);
  std::vector<uint8_t> idx;
  std::vector<uint16_t> val;
  for (const auto& t : d.toks) {
    uint8_t n = 0;
    for (int k = 0; k < WXAI_TOKEN_F; ++k)
      if (t.f[k] != 0) {
        idx.push_back(static_cast<uint8_t>(k));
        val.push_back(to_half(t.f[k]));
        ++n;
      }
    o.put(n);
  }
  o.put(idx.data(), idx.size());
  o.put(val.data(), val.size() * 2);
}

struct Game {
  bool ok = false;
  int winner = 0;
  int kind = 0;     // 0 배우는 신경망끼리(또는 증류), 1 대 지금 AI, 2 대 스냅숏
  int learner = 0;  // kind 1·2에서 배우는 자리
  std::vector<Decision> dec;
};

// seats: 자리마다 신경망 파일 내용(빈 문자열 = 지금 AI), learn: 기록할 자리
bool play_game(uint64_t seed, const std::vector<std::string>& pool, int every, const std::string* seats, const bool* learn, Game& g) {
  const uint64_t h = mix(seed);
  const std::string& d0 = pool[h % pool.size()];
  const std::string& d1 = pool[(h >> 32) % pool.size()];
  Decision pending[2];
  bool has[2]{};
  int seen[2]{};
  std::function<void(int, wxai*)> on_decision = [&](int seat, wxai* ai) {
    has[seat] = false;
    if (!learn[seat]) return;
    const size_t T = wxai_tokens(ai, nullptr, 0, nullptr, 0);
    if (T < 3) return;
    Decision& d = pending[seat];
    d.toks.resize(T);
    wxai_tokens(ai, nullptr, 0, d.toks.data(), T);
    const wxai_token& rq = d.toks[1];
    d.type = 0;
    for (uint8_t k = 0; k < 4; ++k)
      if (rq.f[k] != 0) d.type = k;
    d.C = 0;
    for (const auto& t : d.toks) d.C += t.type == WXAI_TOKEN_OPTION;
    d.lo = static_cast<uint16_t>(std::lround(rq.f[4] * 5));
    d.hi = static_cast<uint16_t>(std::min<long>(std::lround(rq.f[5] * 5), d.C));
    d.lo = std::min(d.lo, d.hi);
    if (d.C == 0 || (d.C == 1 && d.lo == d.hi)) return;  // 고를 게 없다
    if ((seen[seat]++ + mix(seed + seat)) % every != 0) return;
    d.seat = static_cast<uint8_t>(seat);
    has[seat] = true;
  };
  std::function<void(int, wxai*)> on_answer = [&](int seat, wxai* ai) {
    if (!has[seat]) return;
    has[seat] = false;
    Decision& d = pending[seat];
    std::vector<uint32_t> idx(wxai_answer_indices(ai, nullptr, 0));
    wxai_answer_indices(ai, idx.data(), idx.size());
    d.picks.assign(idx.begin(), idx.end());
    float logp = 0;
    d.by_nn = static_cast<uint8_t>(wxai_policy_info(ai, &logp, &d.value));
    if (d.by_nn) {
      int stopped = 0;
      d.steps.resize(wxai_policy_steps(ai, nullptr, 0, &stopped));
      wxai_policy_steps(ai, d.steps.data(), d.steps.size(), &stopped);
      d.stopped = static_cast<uint8_t>(stopped);
    } else {
      d.value = 0;
      d.stopped = d.picks.size() < d.hi && d.picks.size() >= d.lo;
    }
    g.dec.push_back(std::move(d));
    d = Decision();
  };
  wxaimatch::Summary sum;
  std::string why;
  if (!wxaimatch::play(seed, d0, d1, true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, &on_decision, nullptr, nullptr,
                       &on_answer, seats))
    return false;
  g.winner = sum.ai_wins ? 0 : 1;  // AI 대 AI: ai_wins는 0번 자리가 이긴 판
  return true;
}

void emit_progress(int done, int total, std::chrono::steady_clock::time_point started) {
  if (!wxjob::enabled()) return;
  const double elapsed = std::chrono::duration<double>(std::chrono::steady_clock::now() - started).count();
  wxjob::emit(wxjob::Out("progress").str("stage", "신경망 기록").num("done", done).num("total", total)
                  .num("eta", done > 0 ? elapsed / done * (total - done) : -1));
}

}  // namespace

int run_record(const Options& opt) {
  const std::string path = opt.out.empty() ? wxtest::data_dir() + "/ai/data/samples/nn.wxn1" : opt.out;
  const std::vector<std::string> pool =
      opt.deck_list.empty() ? wxaimatch::deck_pool(opt.pool, opt.pool.empty()) : wxaimatch::deck_list(opt.deck_list);
  if (pool.empty()) {
    std::printf("FAIL nn-record: 덱 풀(%s)이 비었음\n", opt.pool.c_str());
    return 0;
  }
  std::string why;
  if (!wxaimatch::set_policy("", "", opt.policy_temp, why)) return 0;
  auto read_blob = [](const std::string& p) {
    std::ifstream f(p, std::ios::binary);
    return std::string(std::istreambuf_iterator<char>(f), {});
  };
  const std::string learner = opt.policy.empty() ? std::string() : read_blob(opt.policy);
  if (!opt.policy.empty() && learner.empty()) {
    std::printf("FAIL nn-record: 신경망 파일(%s)을 읽지 못함\n", opt.policy.c_str());
    return 0;
  }
  std::vector<std::string> snaps;
  if (!opt.league.empty()) {
    std::ifstream lf(opt.league);
    for (std::string line; std::getline(lf, line);) {
      while (!line.empty() && (line.back() == '\r' || line.back() == ' ')) line.pop_back();
      if (line.empty()) continue;
      snaps.push_back(read_blob(line));
      if (snaps.back().empty()) {
        std::printf("FAIL nn-record: 리그 스냅숏(%s)을 읽지 못함\n", line.c_str());
        return 0;
      }
    }
  }
  // 머리: 있으면 맞는지 보고 이어 쓴다
  std::error_code ec;
  const bool exists = std::filesystem::exists(path, ec) && std::filesystem::file_size(path, ec) > 0;
  if (exists) {
    std::ifstream in(path, std::ios::binary);
    char head[12]{};
    in.read(head, 12);
    uint32_t F = 0, ver = 0;
    std::memcpy(&F, head + 4, 4);
    std::memcpy(&ver, head + 8, 4);
    if (std::memcmp(head, "WXN1", 4) != 0 || F != WXAI_TOKEN_F || ver != 2) {
      std::printf("FAIL nn-record: %s는 형식이 다름(WXN1 버전 2, 특징 %d개여야 함)\n", path.c_str(), WXAI_TOKEN_F);
      return 0;
    }
  } else {
    std::filesystem::create_directories(std::filesystem::path(path).parent_path(), ec);
  }
  std::ofstream out(path, std::ios::binary | std::ios::app);
  if (!out) {
    std::printf("FAIL nn-record: %s를 열지 못함\n", path.c_str());
    return 0;
  }
  if (!exists) {
    Buf h;
    h.put("WXN1", 4);
    h.put(static_cast<uint32_t>(WXAI_TOKEN_F));
    h.put(static_cast<uint32_t>(2));
    out.write(reinterpret_cast<const char*>(h.b.data()), static_cast<std::streamsize>(h.b.size()));
  }
  const std::string count_path = path + ".games";
  long long games0 = 0;
  if (exists) {
    std::ifstream c(count_path);
    c >> games0;
  }
  const int every = std::max(1, opt.every);
  int done = 0, failed = 0;
  long long decisions = 0, bytes = 0;
  int kind_games[3]{}, kind_wins[3]{};  // 상대 종류별 판 수·배우는 쪽 승수(대 지금 AI·스냅숏)
  const auto started = std::chrono::steady_clock::now();
  const int batch = std::max(1, wxpar::threads() * 4);
  for (int b = 0; b < opt.games; b += batch) {
    const int k = std::min(batch, opt.games - b);
    std::vector<Game> res(static_cast<size_t>(k));
    std::vector<uint64_t> seeds(static_cast<size_t>(k));
    for (int j = 0; j < k; ++j) seeds[j] = mix(opt.seed * 2862933555777941757ull + static_cast<uint64_t>(games0 + b + j));
    wxpar::run(k, [&](int j) {
      Game& g = res[j];
      std::string seats[2] = {learner, learner};
      bool learn[2] = {true, true};
      if (!learner.empty()) {
        const uint64_t h = mix(seeds[j] ^ 0x5EA6ull);
        const double u = static_cast<double>(h % 1000000) / 1000000.0;
        g.learner = static_cast<int>((h >> 40) & 1);
        if (u < opt.rule_frac) g.kind = 1;
        else if (u < opt.rule_frac + opt.snap_frac && !snaps.empty()) g.kind = 2;
        if (g.kind) {
          seats[1 - g.learner] = g.kind == 1 ? std::string() : snaps[(h >> 20) % snaps.size()];
          learn[1 - g.learner] = false;
        }
      }
      g.ok = play_game(seeds[j], pool, every, seats, learn, g);
    });
    for (int j = 0; j < k; ++j) {
      emit_progress(b + j + 1, opt.games, started);
      if (!res[j].ok) {
        ++failed;
        continue;
      }
      Buf o;
      o.put(kGameTag);
      o.put(seeds[j]);
      o.put(static_cast<uint8_t>(res[j].winner));
      o.put(static_cast<uint32_t>(res[j].dec.size()));
      for (const auto& d : res[j].dec) encode(d, o);
      out.write(reinterpret_cast<const char*>(o.b.data()), static_cast<std::streamsize>(o.b.size()));
      decisions += static_cast<long long>(res[j].dec.size());
      ++kind_games[res[j].kind];
      kind_wins[res[j].kind] += res[j].winner == res[j].learner;
      bytes += static_cast<long long>(o.b.size());
      ++done;
    }
    out.flush();
    std::ofstream(count_path, std::ios::binary) << (games0 + done) << "\n";
    if (wxjob::enabled())
      wxjob::emit(wxjob::Out("metric").num("games", static_cast<double>(games0 + done)).num("decisions", static_cast<double>(decisions)));
  }
  wxaimatch::set_policy("", "", 0, why);
  if (!opt.report.empty()) {
    std::ofstream r(opt.report, std::ios::binary);
    r << "# 신경망 기록\n\n- `" << path << "`: 이번 " << done << "판(실패 " << failed << "판), 결정 " << decisions << "개(" << every
      << "개 중 하나), " << bytes / (1024 * 1024) << "MB, 누적 " << (games0 + done) << "판\n";
  }
  std::printf("신경망 기록: %d판(누적 %lld판, 실패 %d), 결정 %lld개, %.1fMB → %s\n", done, games0 + done, failed, decisions,
              static_cast<double>(bytes) / (1024 * 1024), path.c_str());
  if (kind_games[1] || kind_games[2])
    std::printf("리그: 끼리 %d판, 대 지금 AI %d판 중 %d승, 대 스냅숏 %d판 중 %d승\n", kind_games[0], kind_games[1], kind_wins[1],
                kind_games[2], kind_wins[2]);
  return done;
}

}  // namespace wxnn
