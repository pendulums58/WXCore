#pragma once
// 행동 태그(docs/ai-phase-b.md 3-2): 효과 처리 기록(wx_set_trace)의 함수 이름 → 「이 고르기·선택지가 하는 일」.
// 번호는 카드 점수표 칸 종류(128 + 태그 = 내 카드, 192 + 태그 = 상대 카드)에 들어가므로 바꾸지 않고 뒤에만 붙인다
#include <cstddef>
#include <cstdint>
#include <cstring>

namespace wxai_impl {

constexpr int kTagCount = 29;  // 0은 없음. 64보다 작아야 한다

struct TagInfo {
  const char* name;
  int rank;  // 고르기에 함수가 여럿 불렸을 때 이 순위가 높은 것(옮기기 > 상태 > 파워 > 효과 부여 > 공개)
};

inline const TagInfo& tag_info(int t) {
  static const TagInfo kTags[kTagCount] = {
      {"", 0},           {"배니시", 4},      {"트래시로", 4},    {"패로", 4},        {"에나로", 4},      {"덱으로", 4},
      {"라이프로", 4},   {"장에 내기", 4},   {"다운", 3},        {"업", 3},          {"동결", 3},        {"파워+", 2},
      {"파워−", 2},      {"파워(가변)", 2},  {"효과 부여", 1},   {"제외", 4},        {"아래에 두기", 4}, {"루리그 덱으로", 4},
      {"루리그 트래시로", 4}, {"이동", 4},   {"체크 존으로", 4}, {"공개", 0},        {"능력 잃기", 3},   {"복사", 3},
      {"뒤집기", 3},     {"비트", 4},        {"드로우", 4},      {"에나 차지", 4},   {"데미지", 4}};
  return kTags[t > 0 && t < kTagCount ? t : 0];
}

// 기록의 함수 이름(UpdatePower는 러너가 값의 부호를 붙여 「UpdatePower+」·「UpdatePower-」) → 태그. 모르면 0
inline int tag_of(const char* f) {
  struct M {
    const char* func;
    int tag;
  };
  static const M kMap[] = {
      {"Banish", 1},           {"SendToTrash", 2},      {"SendToHand", 3},         {"SendToEna", 4},
      {"SendToDeckBottom", 5}, {"SendToDeckPosition", 5}, {"SendToDeckShuffle", 5}, {"SendToLife", 6},
      {"PutOnField", 7},       {"PutOnFieldAttacking", 7}, {"Down", 8},            {"Up", 9},
      {"Freeze", 10},          {"UpdatePower+", 11},    {"UpdatePower-", 12},      {"UpdatePower", 13},
      {"SetPower", 13},        {"RegisterEffect", 14},  {"Exclude", 15},           {"PutUnder", 16},
      {"Soul", 16},            {"AttachFaceDown", 16},  {"Acce", 16},              {"Charm", 16},
      {"SendToLrigDeck", 17},  {"ReturnLrig", 17},      {"SendToLrigTrash", 18},   {"MoveSigni", 19},
      {"SwapSigni", 19},       {"SendToCheck", 20},     {"RevealCards", 21},       {"ConfirmCards", 21},
      {"LoseAbility", 22},     {"BecomeCopy", 23},      {"Flip", 24},              {"Beat", 25},
      {"Draw", 26},            {"EnaCharge", 27},       {"Damage", 28},            {"Crush", 28}};
  if (!f) return 0;
  for (const M& m : kMap)
    if (std::strcmp(m.func, f) == 0) return m.tag;
  return 0;
}

// 한 고르기(또는 선택지)에 불린 함수들(횟수) → 태그. 순위가 가장 높은 것 중 횟수가 가장 많은 것. 가장 많이 불린 함수의
// 4분의 1도 안 되는 것은 가끔 붙는 것(조건부)이라 뺀다. 모르는 함수뿐이면 0
inline int pick_tag(const char* const* funcs, const int* counts, size_t n) {
  int most = 0;
  for (size_t i = 0; i < n; ++i)
    if (tag_of(funcs[i])) most = counts[i] > most ? counts[i] : most;
  int best = 0, best_rank = -1, best_n = 0;
  for (size_t i = 0; i < n; ++i) {
    const int t = tag_of(funcs[i]);
    if (!t || counts[i] * 4 < most) continue;
    const int r = tag_info(t).rank;
    if (r > best_rank || (r == best_rank && counts[i] > best_n)) best = t, best_rank = r, best_n = counts[i];
  }
  return best;
}

}  // namespace wxai_impl
