#pragma once
// 점수 함수 가중치(설계 3-1). 기본값(v0, 손으로 정함) 위에 weights.json의 값을 덮는다. 학습(A5)이 이 값을 고친다
#include <cctype>
#include <cstdlib>
#include <map>
#include <string>

namespace wxai_impl {

class Weights {
 public:
  Weights() {
    // 메인 페이즈 행동
    v_["act_grow"] = 40;          // 어시스트 그로우
    v_["act_key"] = 30;
    v_["act_resona"] = 25;
    v_["act_signi"] = 20;         // 빈 칸에 시그니
    v_["act_signi_level"] = 3;    // 레벨 1당
    v_["act_spell"] = 12;
    v_["act_piece"] = 10;
    v_["act_arts"] = 8;           // 상대 시그니가 있을 때
    v_["act_arts_empty"] = 3;     // 없을 때
    v_["act_ability"] = 5;        // 【起】
    v_["act_repeat"] = 15;        // 같은 행동을 이 턴에 또 고를 때 감점(횟수당)
    // 가드: 라이프 1장 값 > 가드 카드 1장 값이면 막는다(지게 되면 늘 막는다)
    v_["guard_life"] = 6;         // 라이프 1장
    v_["guard_life_low"] = 6;     // ÷(남은 라이프 + 1): 라이프가 적을수록 크다
    v_["guard_card"] = 3;         // 가드 카드 1장
    v_["guard_scarce"] = 4;       // ÷(패의 가드 장수): 가드가 적을수록 크다
    // 에나
    v_["grow_reserve"] = 1;       // 다음 그로우 코스트만큼 남기는 정도(1 = 그대로)
    v_["ena_demand"] = 4;         // 지불할 때 덱이 많이 요구하는 색을 남긴다(수요 비율 × 이 값)
    v_["ena_multicolor"] = 2;     // 여러 색 카드를 남긴다(색 수당)
    v_["charge_demand"] = 2;      // 에나 차지는 수요가 큰 색을 먼저
    // 위협 = 몸값 + 제약값 × 내 덱과의 관련도(설계 3-5)
    v_["threat_body"] = 1;
    v_["threat_restrict"] = 6;
  }

  double operator[](const char* k) const {
    auto it = v_.find(k);
    return it == v_.end() ? 0 : it->second;
  }
  int generation() const { return generation_; }

  // {"generation": N, "weights": {"이름": 값, ...}}. 모르는 이름도 담아 둔다(다음 버전 호환)
  void load(const char* json) {
    if (!json) return;
    const std::string s = json;
    size_t pos = 0;
    while ((pos = s.find('"', pos)) != std::string::npos) {
      const size_t end = s.find('"', pos + 1);
      if (end == std::string::npos) break;
      const std::string key = s.substr(pos + 1, end - pos - 1);
      size_t p = end + 1;
      while (p < s.size() && std::isspace(static_cast<unsigned char>(s[p]))) ++p;
      pos = end + 1;
      if (p >= s.size() || s[p] != ':') continue;
      ++p;
      while (p < s.size() && std::isspace(static_cast<unsigned char>(s[p]))) ++p;
      char* num_end = nullptr;
      const double v = std::strtod(s.c_str() + p, &num_end);
      if (num_end == s.c_str() + p) continue;  // 숫자가 아니다(객체·문자열)
      if (key == "generation") generation_ = static_cast<int>(v);
      else v_[key] = v;
    }
  }

 private:
  std::map<std::string, double> v_;
  int generation_ = 0;
};

}  // namespace wxai_impl
