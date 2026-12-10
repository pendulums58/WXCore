#pragma once
// 신경망 정책의 입력(ai-design 3-7): 뷰(FieldModel) + 요청을 토큰 묶음으로. 손으로 만든 판단(위협·점수표)은 넣지 않는다.
// 순서: [판, 요청, 카드…, 후보(요청의 선택지 순)…, 그만]. 후보 수 = 선택지 수(YES_NO는 2)
#include <cstdint>
#include <functional>
#include <vector>

#include "ai_brain.h"
#include "ai_request.h"
#include "field_model.h"
#include "wx_ai.h"

namespace wxai_impl {

using Token = wxai_token;
using StaticFn = std::function<const CardStatic&(uint32_t cid)>;

// 카드 몫 특징(카드·후보 토큰 공통)의 자리. 후보 토큰은 그 뒤에 행동 몫을 더 쓴다
namespace tf {
constexpr int kKnown = 0, kMine = 1, kZone = 2 /* 16칸: 존 종류 */, kSlot = 18 /* 3칸: 시그니 존 왼·가운데·오른 */,
              kType = 21 /* 12칸 */, kColor = 33 /* 6칸: 백적청녹흑 + 무색 */, kLevel = 39, kLimit = 40, kPower = 41,
              kKeyword = 42 /* 9칸 */, kDown = 51, kFrozen = 52, kDrive = 53, kAwake = 54, kHosted = 55, kUnder = 56,
              kAttached = 57, kGranted = 58, kFaceUp = 59, kPicked = 60, kCost = 61, kGuard = 62, kBurst = 63,
              kValue = 64, kToSlot = 65 /* 3칸: 행동이 놓을 시그니 존 */, kToMine = 68, kBlocked = 69,
              kFrontOpen = 70 /* 시그니 존의 카드: 정면 칸이 비었다(어택이 대미지) */, kDeckLeft = 71 /* 남은 덱 토큰: 장수 / 4 */;
}

// deck: 내 덱 리스트(cid, 장수만큼 반복. 루리그 덱 포함 가능)
void build_tokens(const wxframe::FieldModel& f, const Request& r, uint8_t me, const StaticFn& st, const std::vector<uint32_t>& deck,
                  const std::vector<uint8_t>& picked, const std::vector<uint8_t>& blocked, std::vector<Token>& out);

// 후보 수(YES_NO는 2)
inline size_t token_options(const Request& r) { return r.type == WX_REQ_YES_NO ? 2 : r.options.size(); }

}  // namespace wxai_impl
