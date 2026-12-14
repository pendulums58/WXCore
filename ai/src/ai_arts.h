#pragma once
// 아츠 효과 프로필: 일본어 텍스트에서 「상대 시그니에게 무엇을 몇 체」만 읽는다(킬각·위기 판단용).
// 면을 비우는 효과(바니시·패·트래시·에나·덱으로)와 비우지 않는 효과(다운·동결·어택 금지)를 나눈다.
// 다 읽지 못한다: 조건부로 면 수가 바뀌는 것(「代わりに」)은 기본 면 수만 쓰고 variable, 모드 선택은 modal로 표시한다
#include <cstdint>
#include <string>
#include <vector>

namespace wxai_impl {

struct ArtsClause {
  enum Kind : uint8_t { Clear, Down, Freeze, NoAttack, Minus };
  Kind kind = Clear;
  int count = 1;    // 몇 체(「すべて」는 kAll)
  int minus = 0;    // Minus: 파워 감소량
  int level_sum = 0;  // 「レベルの合計がN以下になるように好きな数」(0 = 없음): 레벨 낮은 것부터 합이 N까지
  int max_power = 0;  // 「パワーN以下の」(0 = 제한 없음)
  int min_power = 0;  // 「パワーN以上の」
  bool fits(int power) const { return (!max_power || power <= max_power) && (!min_power || power >= min_power); }
  static constexpr int kAll = 99;
};

struct ArtsProfile {
  std::vector<ArtsClause> clauses;  // 상대 시그니에게 거는 효과
  bool modal = false;               // 「以下の…から…選ぶ」
  bool variable = false;            // 「代わりに」 등으로 면 수가 바뀐다(기본 면 수만 담았다)
  // 효과가 「ターン終了時まで」(이번 턴) 어택 금지뿐이다(다른 효과 문장 없음): 내 턴에 쓰면 아무 일도 없다(ナンバー・バインド 등)
  bool idle_on_own_turn = false;
  // 효과가 모두 지금 장의 상대 시그니에게만 건다(「次の」 없음, 모드 아님): 상대 장이 비면 아무 일도 없다(사용자 관전 2026-12-14)
  bool needs_targets = false;
  // 「レベルNのルリグが…レベルを無視してグロウ」(ビカム・ユアセルフ): 센터가 레벨 N이 아니면 헛쓴다(사용자 관전 2026-12-14). 0 = 없음
  int grow_skip_level = 0;
  bool interacts() const { return !clauses.empty(); }
  // 상대 시그니(파워, 레벨) 가운데 몇 체의 면을 비울 수 있나(Minus는 파워 이하만)
  int clear_capacity(const std::vector<std::pair<int, int>>& targets) const;
  // 몇 체의 어택을 막을 수 있나(비움·다운·동결·어택 금지, Minus는 파워 이하만)
  int stop_capacity(const std::vector<std::pair<int, int>>& targets) const;
  std::string describe() const;  // 케이스·확인 표용
};

ArtsProfile parse_arts(const std::string& ja);

}  // namespace wxai_impl
