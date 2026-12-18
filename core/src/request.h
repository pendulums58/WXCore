#pragma once
// 선택 요청. 코어는 후보와 개수 조건을 보내고, 응답을 검증한다(propose → validate).
// 메시지·가시성·확정 전 취소는 1d에서 붙인다.
#include <functional>
#include <string>
#include <vector>

#include "common.h"
#include "effect.h"

namespace wx {

enum class ReqType : uint8_t {
  YesNo,         // options = {0,1}, 하나 고름
  SelectCards,   // options = CardIdx
  SelectOption,  // options = 선택지 번호(트리거 순서 등)
  SelectAction,  // options = actions() 인덱스
};

enum ReqHint : uint32_t {
  HINT_NONE,
  HINT_MULLIGAN,
  HINT_START_LRIG,
  HINT_CENTER_LRIG,
  HINT_ENA_CHARGE,
  HINT_GROW,
  HINT_PAY_ENA,
  HINT_MAIN,
  HINT_REMOVE,
  HINT_ATTACK_SIGNI,
  HINT_ATTACK_LRIG,
  HINT_GUARD,
  HINT_DISCARD,
  HINT_TRIGGER_ORDER,
  HINT_USE_TRIGGER,
  HINT_LIFEBURST,
  HINT_RULE_TRASH,
  HINT_SCRIPT,
  HINT_PRE_ATTACK,  // 프리어택 스텝(턴 플레이어)
  HINT_DEFENSE,     // 디펜스 스텝(비턴 플레이어)
  HINT_CUTIN,       // 스펠 컷인
  HINT_TARGET,
  HINT_MODE,    // 모드 선택(「以下の２つから１つを選ぶ」). 선택지 = 0부터 번호
  HINT_SELECT,  // 효과의 카드 선택(대상 아님)
  HINT_ZONE,    // 놓을 존 고르기. 선택지 = 존 번호
  HINT_EXCEED,  // 엑시드 코스트로 루리그 아래 카드 고르기
  HINT_ENCORE,  // 앙코르 코스트를 낼까(예/아니오)
  HINT_DECLARE, // 숫자 선언. 선택지 = 그 숫자
  HINT_ORDER,   // 순서 정하기(고른 순서대로 놓는다)
  HINT_BET,     // ベット할까(예/아니오. 용어집: ベット)
  HINT_RESONA,  // 레조나 출현 조건으로 트래시에 둘 카드(용어집: 出現条件)
  HINT_TRAP,      // 【トラップ】을 표면으로 할까(예/아니오). 아래 HINT_ANNOUNCE까지 API 2.5
  HINT_ANNOUNCE,  // 카드명 선언. 선택지 = 제안할 cid(자기 카드). 다른 cid도 된다
  HINT_PILE,      // 두 묶음 중 하나. 선택지 = 장수 * 2 + 묶음 번호(「手札を裏向きで２つの束に分ける」 WX25-P2-022)
  HINT_BOND,      // 絆を獲得する: 카드명 선언. 선택지 = 고를 수 있는 cid(생도 카드명)뿐(용어집: 絆)
  HINT_CLASS,     // クラス１つを宣言する: 선택지 = 클래스 코드(class_code. 系統 0이면 種族만, 용어집: クラス)
  HINT_REARRANGE, // 「配置し直す」: 옮길 시그니 하나(0장이면 끝). 옮길 때마다 다시 묻는다
};

// 응답 거부 사유(WX_RETRY_*)와 문장의 숫자(없으면 0). MSG_RETRY로 보낸다
struct Retry {
  uint16_t code = 0;
  int32_t arg = 0;
};

struct Request {
  ReqType type = ReqType::YesNo;
  PlayerId player = 0;
  uint32_t hint = HINT_NONE;
  std::vector<uint32_t> options;
  uint32_t min = 1, max = 1;
  bool secret = false;      // 고른 것을 상대에게 알리지 않는다(「対戦相手に見せずに」): MSG_CHOICE를 고른 쪽에만
  bool cancelable = false;  // 확정 전 선택이면 취소해서 처음으로 돌아갈 수 있다(아레나식)
  // 무엇에 대한 요청인가(카드). 비어 있으면 처리 중인 효과의 카드로 채운다
  CardIdx source = kNoCard;
  // SELECT_OPTION: 선택지마다의 카드(동시 트리거 순서 등). 비어 있으면 없음
  std::vector<CardIdx> option_cards;
  // 효과 설명 번호(0 = 없음). source_desc가 비면 처리 중인 효과의 것으로 채운다
  uint32_t source_desc = 0;
  std::vector<uint32_t> option_descs;  // SELECT_OPTION 선택지마다
  // 있으면 후보 목록 대신 이것으로 판정한다(카드명 선언)
  std::function<bool(uint32_t)> accept;
  // 개수·후보 검사 뒤의 추가 검증(에나 지불 등). 거부하면 이유를 채운다.
  std::function<bool(const std::vector<uint32_t>&, Retry&)> check;
};

struct Response {
  std::vector<uint32_t> picks;
  bool cancel = false;
};

bool validate(const Request& req, const Response& res, Retry& why);
// 로그·러너용 한국어 문장(화면 문장은 프레임이 strings.conf의 !retry로 만든다)
std::string retry_text(const Retry& r);

enum class ActionKind : uint8_t { EndPhase, PlaySigni, Remove, UseCard, UseAbility, Grow, PlayKey, PlayResona };

struct Action {
  ActionKind kind = ActionKind::EndPhase;
  CardIdx card = kNoCard;
  ZoneId zone = kNoZone;
  EffectId effect = 0;  // UseCard: 카드의 ACTIVATE 효과, UseAbility: 【起】
  // Grow: card = 루리그 덱의 그로우할 카드, zone = 그 아래가 될 루리그가 있는 존(어시스트)
  // PlayResona: card = 루리그 덱의 레조나, effect = 그 EFFECT_RESONA
  PlayerId player = 0;
};

}  // namespace wx
