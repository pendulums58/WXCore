#include "request.h"

#include "wx_api.h"

#include <algorithm>
#include <string>

namespace wx {

bool validate(const Request& req, const Response& res, Retry& why) {
  if (res.cancel) {
    if (req.cancelable) return true;
    why = {WX_RETRY_NO_CANCEL};
    return false;
  }
  const auto& p = res.picks;
  if (p.size() < req.min || p.size() > req.max) {
    why = {WX_RETRY_COUNT};
    return false;
  }
  for (size_t i = 0; i < p.size(); ++i) {
    if (req.accept ? !req.accept(p[i]) : std::find(req.options.begin(), req.options.end(), p[i]) == req.options.end()) {
      why = {WX_RETRY_NOT_OPTION};
      return false;
    }
    if (std::find(p.begin(), p.begin() + i, p[i]) != p.begin() + i) {
      why = {WX_RETRY_TWICE};
      return false;
    }
  }
  if (req.check && !req.check(p, why)) return false;
  return true;
}

std::string retry_text(const Retry& r) {
  const char* fmt = nullptr;
  switch (r.code) {
    case WX_RETRY_NO_CANCEL: fmt = "취소할 수 없는 선택"; break;
    case WX_RETRY_COUNT: fmt = "개수가 맞지 않음"; break;
    case WX_RETRY_NOT_OPTION: fmt = "후보에 없는 선택"; break;
    case WX_RETRY_TWICE: fmt = "같은 것을 두 번 고름"; break;
    case WX_RETRY_START_LRIG_COUNT: fmt = "시작 루리그는 1장 또는 3장"; break;
    case WX_RETRY_NO_CENTER: fmt = "센터가 될 루리그가 없음"; break;
    case WX_RETRY_AS_ENA_LIMIT: fmt = "에나처럼 낼 수 있는 카드는 한 턴에 정해진 장수까지만 낸다"; break;
    case WX_RETRY_ENA_COLOR: fmt = "고른 에나가 비용 색과 맞지 않음"; break;
    case WX_RETRY_EXTRA_COST: fmt = "추가 코스트를 낼 수 없음"; break;
    case WX_RETRY_GUARD_BY_THREE: fmt = "가드 아이콘 카드 1장 또는 패 3장이 가드 1번"; break;
    case WX_RETRY_GUARD_PER: fmt = "가드 한 번에 %d장을 버려야 함"; break;
    case WX_RETRY_GUARD_CARD: fmt = "그 카드로는 가드할 수 없음"; break;
    case WX_RETRY_EXCEED: fmt = "엑시드 조건에 맞지 않는 카드"; break;
    case WX_RETRY_RISE: fmt = "ライズ 조건에 맞지 않는 조합"; break;
    case WX_RETRY_LIMIT: fmt = "리미트를 넘는다"; break;
    case WX_RETRY_CHECK_ERROR: fmt = "선택 검증 오류"; break;
    case WX_RETRY_CHECK: fmt = "카드 조건에 맞지 않는 조합"; break;
    case WX_RETRY_MUST_TARGET: fmt = "가능하면 대상으로 해야 하는 시그니"; break;
    case WX_RETRY_BAD_HANDLE: fmt = "모르는 카드 handle"; break;
    case WX_RETRY_RESONA_COUNT: fmt = "출현 조건 장수가 맞지 않음"; break;
    case WX_RETRY_RESONA_CARD: fmt = "출현 조건에 맞지 않는 카드"; break;
    case WX_RETRY_RESONA_GROUP: fmt = "출현 조건에 맞지 않는 조합"; break;
    case WX_RETRY_RESONA_LEVEL: fmt = "루리그 레벨보다 높음"; break;
    case WX_RETRY_RESONA_LIMIT_COND: fmt = "한정 조건"; break;
    case WX_RETRY_RESONA_LIMIT: fmt = "리미트를 넘음"; break;
    case WX_RETRY_RESONA_ZONE: fmt = "놓을 시그니 존이 없음"; break;
    default: return "거부 " + std::to_string(r.code);
  }
  std::string s = fmt;
  if (const size_t at = s.find("%d"); at != std::string::npos) s.replace(at, 2, std::to_string(r.arg));
  return s;
}

}  // namespace wx
