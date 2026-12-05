#pragma once
// 에나 비용. 표기는 MTG식 {W}{R}{U}{G}{B}{C}, 혼성 {W/B}(설계: 데이터).
#include <cstdint>
#include <string>
#include <vector>

namespace wx {

// 기호 하나 = 낼 수 있는 색 비트. 0 = 무색(어느 에나든 된다)
std::vector<uint8_t> parse_ena_cost(const std::string& cost);

// 코스트에서 symbols의 기호를 하나씩 뺀다. 없는 기호는 빼지 않는다(WD16-023 FAQ 2)
std::string reduce_ena_cost(std::string cost, const std::string& symbols);

// 고른 에나(각 카드의 현재 색)가 비용과 정확히 맞는가.
// 장수가 같아야 하고, 색 기호마다 그 색을 가진 카드를 하나씩 대응시킬 수 있어야 한다.
bool ena_pays(const std::vector<uint8_t>& cost, const std::vector<uint8_t>& colors);

// 가진 에나 중 일부로 낼 수 있는가
bool ena_can_pay(const std::vector<uint8_t>& cost, const std::vector<uint8_t>& colors);

// 지불 수단 하나: 에나 존의 카드, 또는 「…を支払える」 카드(WXK02-023의 키)
struct PaySource {
  uint32_t card = 0;
  uint8_t colors = 0;     // 기호 하나로 낼 때의 색
  bool colorless = true;  // 기호 하나로 《無》를 낼 수 있다
  bool single = true;     // 기호 하나로 낼 수 있다
  // 한 장으로 여러 기호(「《緑》《緑》を支払う際、代わりに…」 WX09-032, 「好きな色のエナ２つ」 WXK02-023). multi_max 0이면 없음
  uint8_t multi_colors = 0;
  bool multi_colorless = false;
  uint8_t multi_min = 0, multi_max = 0;
  uint64_t via = 0;  // EFFECT_PAY_AS_ENA로 낸다: 그 효과의 열쇠(pay_as_ena_key). 한 턴 장수 제한을 본다. 0이면 아님
};

// 고른 수단(picked)을 모두 써서 비용을 정확히 낼 수 있는가
bool pay_exact(const std::vector<uint8_t>& cost, const std::vector<PaySource>& picked);
// 가진 수단 중 일부로 낼 수 있는가
bool pay_possible(const std::vector<uint8_t>& cost, const std::vector<PaySource>& all);

}  // namespace wx
