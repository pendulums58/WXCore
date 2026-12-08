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
    // 아츠(루리그 덱, 한 번 쓰면 끝): 킬각·위기에만 쓰고 평소에는 아낀다
    v_["arts_lethal"] = 40;       // 면을 비우면 이번 턴에 이긴다
    v_["arts_defend"] = 30;       // 이번 상대 어택으로 진다(막는 만큼 비례)
    v_["arts_waste"] = 5;         // 필요보다 많이 비우는(막는) 면 하나당 감점: 2면이면 2면짜리를
    v_["arts_idle"] = -3;         // 평소
    v_["arts_scarce"] = 4;        // ÷남은 아츠 수: 적을수록 더 아낀다
    v_["arts_utility"] = 6;       // 상대 시그니에 안 거는 아츠(드로·서치 등)
    v_["lethal_guard"] = 1;       // 1이면 상대 패가 있을 때 루리그 어택은 가드된다고 본다
    v_["act_ability"] = 5;        // 【起】
    v_["key_sacrifice"] = 8;      // 키를 장에서 루리그 트래시에 두는 【起】 감점(키가 장에 있는 값)
    // 시그니를 낼 칸(정면 상황)
    v_["place_open_front"] = 4;   // 정면이 비었다: 다음 턴 어택이 대미지
    v_["place_beats_front"] = 2;  // 정면 상대 시그니가 나보다 약하다: 어택하면 바니시
    v_["place_block"] = 0;        // 정면이 나보다 세다: 막기만 한다
    v_["place_block_low_life"] = 6;  // ÷(내 라이프 + 1): 라이프가 적으면 막는 값(다음 턴 대미지 하나)
    v_["place_down_user_open"] = 6;  // 다운 코스트 【起】로 일하는 시그니가 정면이 빈 칸에 놓이면 감점
    v_["down_ability_open_lane"] = 6;  // 정면이 빈 시그니가 다운 코스트 【起】를 쓸 때 감점(어택을 버린다)
    v_["threat_up_attacker"] = 6;
    v_["card_value"] = 0;  // 카드 점수표(셀프 플레이에서 배운 V 상승, 같은 종류 평균 대비) × 이 값(내 턴). 0이면 끔
    v_["card_value_opp"] = 0;  // 같은 것(상대 턴)
    v_["card_pick"] = 0;  // 카드 고르기(A5i): 카드 점수표의 고르기 칸(32 + 힌트 = 내 카드, 96 + 힌트 = 상대 카드) × 이 값을 고르는 점수에. 0이면 끔
    v_["pick_model"] = 0;  // 고르기 모델(A5k): 카드 점수표의 "pick_model"(판과 견준 카드 특징의 가중치, V 단위) × 이 값을 고르는 점수에. 0이면 끔
    v_["action_model"] = 0;  // 행동 이득 모델(ai-design 3-6, ai/data/action_model.json): 후보마다 예측한 이득(V 단위) × 이 값을 행동·카드 고르기 점수에. 0이면 끔
    v_["combo_value"] = 0;  // 연계 보너스(A5f): 같은 턴 내 직전 행동 → 이 행동의 이득(카드 점수표가 설명하는 몫을 뺀 나머지) × 이 값. 0이면 끔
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
    // 패에 남길 시그니(에나 차지·버리기): 낼 수 있는 시점
    v_["keep_playable"] = 3;      // 지금 레벨로 낼 수 있다
    v_["keep_next_level"] = 1.5;  // 다음 그로우 뒤에 낼 수 있다
    v_["keep_far_level"] = 2;     // 그보다 높은 레벨 하나당 깎는다
    v_["charge_stop_margin"] = 2;  // 에나가 「덱이 쓸 에나(다음 그로우·가장 비싼 아츠) + 이 값」 이상이면 차지하지 않는다
    v_["encore"] = 0;             // 1이면 앙코르를 한다
    v_["arts_level_sum"] = 1;     // 1이면 「レベルの合計がN以下になるように好きな数」를 레벨로 계산(0이면 1체)
    v_["mode_by_plan"] = 1;       // 1이면 킬각·위기 계획 중 모드 아츠의 모드를 문장으로 고른다
    // 위협 = 몸값 + 제약값 × 내 덱과의 관련도(설계 3-5)
    v_["threat_body"] = 1;
    v_["threat_restrict"] = 6;
  }

  double operator[](const char* k) const {
    auto it = v_.find(k);
    return it == v_.end() ? 0 : it->second;
  }
  // 이름이 없으면 def(executor 규칙 가산점·문턱값 x.<이름>)
  double get(const std::string& k, double def) const {
    auto it = v_.find(k);
    return it == v_.end() ? def : it->second;
  }
  int generation() const { return generation_; }
  const std::map<std::string, double>& all() const { return v_; }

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
