#pragma once
// AI 전용 PRNG(xoshiro256**, splitmix64로 시드). 코어 PRNG와 따로 둔다.
// 표준 라이브러리 분포·shuffle은 구현마다 결과가 달라서 쓰지 않는다
#include <cstdint>
#include <utility>
#include <vector>

namespace wxai_impl {

class Rng {
 public:
  void seed(uint64_t v) {
    for (auto& x : s_) {
      v += 0x9E3779B97F4A7C15ull;
      uint64_t z = v;
      z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
      z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
      x = z ^ (z >> 31);
    }
  }
  uint64_t next() {
    const uint64_t r = rotl(s_[1] * 5, 7) * 9;
    const uint64_t t = s_[1] << 17;
    s_[2] ^= s_[0];
    s_[3] ^= s_[1];
    s_[1] ^= s_[2];
    s_[0] ^= s_[3];
    s_[2] ^= t;
    s_[3] = rotl(s_[3], 45);
    return r;
  }
  // [0, n). n이 0이면 0
  uint32_t below(uint32_t n) { return n ? static_cast<uint32_t>(next() % n) : 0; }
  template <class T>
  void shuffle(std::vector<T>& v) {
    for (size_t i = v.size(); i > 1; --i) std::swap(v[i - 1], v[below(static_cast<uint32_t>(i))]);
  }

 private:
  static uint64_t rotl(uint64_t x, int k) { return (x << k) | (x >> (64 - k)); }
  uint64_t s_[4]{};
};

}  // namespace wxai_impl
