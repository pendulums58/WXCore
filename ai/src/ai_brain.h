#pragma once
// 판단(A2 점수 함수 v0). 요청마다 첫 응답을 고른다. 고를 수 없으면 false(무작위로 넘긴다)
#include <cstdint>
#include <map>
#include <string>
#include <tuple>
#include <vector>

#include "ai_request.h"
#include "ai_rng.h"
#include "field_model.h"
#include "wx_api.h"

namespace wxai_impl {

// 카드 인쇄 값(카드 데이터 콜백에서 복사)
struct CardStatic {
  bool known = false;
  uint32_t type = 0;
  uint8_t color = 0;
  int32_t level = 0, limit = 0, power = 0;
  std::vector<uint8_t> cost;  // 에나 코스트: 색 비트 묶음 하나가 1개. 0x3F = 아무 색(《無》)
  bool guard = false, life_burst = false;
};

class Brain {
 public:
  void setup(uint8_t me, wx_card_reader reader, void* user) {
    me_ = me;
    reader_ = reader;
    user_ = user;
  }
  bool enabled() const { return reader_ != nullptr; }
  bool choose(const wxframe::FieldModel& f, const Request& r, Rng& rng, std::vector<uint32_t>& out);
  // 고른 행동이 거부되거나 취소되면 이 턴에는 다시 고르지 않는다(같은 행동을 되풀이하지 않게)
  void on_failed(const Request& r);

 private:
  using ActKey = std::tuple<uint8_t, uint32_t, uint32_t>;  // 행동 종류·카드 cid·효과

  const CardStatic& card_static(uint32_t cid);
  uint16_t zone_of(uint8_t owner, const char* name);
  std::vector<const wx_card_info*> cards_in(uint8_t owner, const char* name);
  int life(uint8_t p) { return static_cast<int>(cards_in(p, "life_cloth").size()); }
  double value(uint32_t handle);   // 내 카드의 가치(버리거나 에나로 보낼 때 낮은 것부터)
  double threat(uint32_t handle);  // 상대 카드의 위협(배니시 등 대상으로 높은 것부터)
  int grow_reserve();              // 다음 그로우에 남길 에나 수

  bool action(const Request& r, std::vector<uint32_t>& out);
  bool pay_ena(const Request& r, std::vector<uint32_t>& out);
  bool attack_signi(const Request& r, std::vector<uint32_t>& out);
  bool guard(const Request& r, std::vector<uint32_t>& out);
  void pick_by(const Request& r, bool high, double (Brain::*score)(uint32_t), uint32_t k, std::vector<uint32_t>& out);
  void pick_targets(const Request& r, std::vector<uint32_t>& out);

  uint8_t me_ = 0;
  wx_card_reader reader_ = nullptr;
  void* user_ = nullptr;
  const wxframe::FieldModel* f_ = nullptr;
  Rng* rng_ = nullptr;
  std::map<uint32_t, CardStatic> cards_;
  uint32_t turn_ = 0xFFFFFFFF;
  std::map<ActKey, int> used_;     // 이 턴에 고른 행동 횟수
  std::map<ActKey, bool> failed_;  // 이 턴에 거부·취소된 행동
  ActKey last_{};
  bool last_valid_ = false;
};

}  // namespace wxai_impl
