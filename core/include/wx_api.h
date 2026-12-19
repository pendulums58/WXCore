/* WIXOSS 시뮬레이터 코어 공개 C API. 외부에 노출하는 것은 이 헤더뿐이다.
 *
 * 루프
 *   wx_create_duel → wx_add_deck ×2 → wx_start →
 *   반복 { wx_process; wx_get_messages(뷰마다); NEED_RESPONSE면 wx_set_response }
 *
 * 메시지 형식(리틀엔디언 바이너리)
 *   메시지 하나 = u32 size(뒤따르는 바이트 수) + u16 type + 본문
 *   카드는 handle(객체 번호)로 가리킨다. 장을 떠나거나 셔플되면 handle이 바뀐다.
 *   비공개 카드는 그 뷰에 cid 0으로 온다.
 *
 *   MSG_START      u8 first_player (선공을 정한 그 자리, 引き直し 전)
 *   MSG_ZONES      u16 n, n × { u16 id, u8 owner, u8 kind, u8 absent, u8 name_len, char name[],
 *                               u8 n_adj, u16 adj[], u16 front }
 *   MSG_NEW_TURN   u8 player, u32 turn_count
 *   MSG_NEW_PHASE  u32 phase
 *   MSG_MOVE       u32 old_handle, u32 new_handle, u32 cid, u16 from_zone, u16 to_zone,
 *                  u8 pos(0 맨 위/1 맨 아래), u8 kind(0 이동/1 아래에 둠/2 붙임/3 뒷면/4 【トラップ】/5 【シード】/6 【マジックボックス】/
 *                  7 그 밖의 시그니 존 뒷면 층),
 *                  u32 host_handle(kind 7이면 층 번호), u8 face_up, u16 print(판본, 모르면 0)
 *   MSG_SHUFFLE    u16 zone, u16 n, u32 handles[n] (아래→위)
 *   MSG_FLAGS      u32 handle, u32 flags
 *   MSG_REVEAL     u32 handle, u32 cid, u16 print (앞면이 됨·공개)
 *   MSG_ATTACK     u32 handle
 *   MSG_BATTLE     u32 attacker, u32 defender, i32 attacker_power, i32 defender_power
 *   MSG_DAMAGE     u8 player
 *   MSG_REFRESH    u8 player
 *   MSG_TRIGGER    u8 player, u32 handle(0 = 카드 아님), u32 desc
 *   MSG_REQUEST    u8 type, u8 player, u32 hint, u32 min, u32 max, u16 n, n × 선택지, u8 cancelable,
 *                  u32 source(무엇에 대한 요청인가: 카드 handle, 0 = 없음), u32 source_desc
 *                  선택지: SELECT_CARDS면 u32 handle,
 *                  SELECT_ACTION이면 u8 kind + u32 handle + u16 zone + u32 effect + u32 desc,
 *                  그 외 u32 값 + u32 handle(그 선택지의 카드, 0 = 없음) + u32 desc
 *                  desc: 효과 설명 번호 = cid × 32 + slot(0~15 str, 16~30 능력 줄 0~14, 31 라이프 버스트). 0 = 없음
 *                  kind: 0 페이즈 종료, 1 시그니 내기, 2 리무브, 3 카드 사용, 4 【起】, 5 그로우(어시스트), 6 키 내기
 *                  cancelable이면 wx_cancel로 사용 절차를 처음으로 되돌릴 수 있다(확정 전)
 *   MSG_WAITING    u8 player                    (다른 플레이어가 고르는 중)
 *   MSG_RETRY      u8 player, u16 reason(WX_RETRY_*), i32 arg(문장의 %d, 없으면 0). 문장은 프레임이 strings.conf의 !retry로(스키마 8)
 *   MSG_WIN        u8 winner, u8 reason(WX_WIN_*, 3.42)
 *   MSG_COIN       u8 player, u8 coins          (가진 코인 수)
 *   MSG_MARKER     u16 zone, u8 kind(1 ゲート, 2 ウィルス, 3 ハスターリク), u8 count
 *   MSG_SUBSCRIBERS u8 player, u32 value     (登録者数, 만 명 단위)
 *   MSG_BARRIER    u8 player, u8 signi, u8 lrig, u8 liver  (【シグニバリア】·【ルリグバリア】 개수, API 3.10. 모르는 클라이언트는 건너뛴다. liver는 3.35: 「コラボライバー」 수, 예전 클라이언트는 남는 바이트를 무시)
 *   MSG_BOND       u8 player, u32 cid        (그 카드명의 絆을 새로 얻었다, API 3.24. 모르는 클라이언트는 건너뛴다)
 *   MSG_RESET      (본문 없음) 지금까지 받은 메시지를 모두 버린다. 이어서 처음부터 다시 온다(테스트 모드 되돌리기)
 *
 * 응답(wx_set_response)
 *   SELECT_CARDS: 고른 handle들 / SELECT_ACTION: 선택지 번호 / SELECT_OPTION: 고른 선택지 값 / YES_NO: 0 또는 1
 */
#ifndef WX_API_H
#define WX_API_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define WX_SCHEMA_VERSION 8  /* 8: MSG_RETRY가 문장 대신 사유 번호(WX_RETRY_*), 7: MSG_SUBSCRIBERS, 6: MOVE kind 4(【トラップ】 설치), 2: 요청에 source·선택지 카드·desc, 3: MSG_TRIGGER에 desc, 4: MOVE·REVEAL에 print, 5: MARKER 2 ウィルス */

/* 코어 API 버전. 프레임은 major가 같은 코어 DLL만 쓴다(저장소로 받은 코어가 안 맞으면 동봉 코어).
 * 함수·구조체를 바꾸거나 빼면 major, 덧붙이기만 하면 minor를 올린다 */
#define WX_API_VERSION_MAJOR 3  /* 3: wx_card_data.setcodes(카드군), 2: wx_card_data의 클래스·루리그 타입·한정 조건이 ID 배열 */
#define WX_API_VERSION_MINOR 46 /* 3.46: wx_query_zone_effects(「シグニゾーン１つを指定する」로 고른 존에 걸린 효과, 존 정보), 3.45: WX_HINT_REARRANGE(배치 다시 하기 전용 물음), Duel.Rearrange가 치어 존의 시그니도 시그니 존으로 옮긴다(용어집: チアゾーン 2), 3.44: Duel.SelectSecretOption(고른 것을 상대에게 알리지 않는 선택), 3.43: Duel.CanGrow(c, p), 3.42: wx_surrender(항복·시간 초과·연결 끊김), MSG_WIN 끝에 이유(WX_WIN_*), 3.41: Duel.ChangeControl(컨트롤 변경), Duel.AddPlayerCounter·GetPlayerCounter(오리카용), 3.40: EFFECT_LEAVE_GUARD label 3(「場を離れる場合、代わりに」, 원인을 가리지 않는다)·Duel.GetLeaveGuards(c, reason), 3.39: 시그니 존 뒷면 층 일반화(wx_query_layers·flags 8192, MSG_MOVE kind 7, Duel.SetLayer·OpenLayer·GetLayerCard·c:GetLayer, LAYER_*, LOCATION_FACEDOWN, EVENT_FACEDOWN_SET·OPENED), 3.38: Duel.GetChainPlayer, Duel.UseAs(그 카드의 효과로), EFFECT_NEGATE_NEXT_ATTACK label 1(시그니 어택만), EFFECT_MUST_ATTACK label 1(다른 시그니보다 먼저)·코스트가 드는 어택은 강제 아님, 정면 강제는 코스트·잠긴 칸 제외, 검색 범위의 LOCATION_UNDER·SOUL·ACCE(붙은 카드), 3.37: EVENT_EFFECT_TO_ENA(효과 하나로 에나에, SPDi43-13), Duel.GetEnaPlacedThisTurn의 셋째 인자 from(놓이기 전 위치, WXDi-P02-074), 코어가 키워드 획득을 감시해 aux.EVENT_KEYWORD_GAINED(WXDi-P04-035), c:GetCheckOrder()(WXDi-P12-036), Duel.Crush의 크러시한 카드는 장 밖 핸들러도(WXDi-P12-030), WX_HINT_CLASS·Duel.AnnounceClass(클래스 선언), 3.36: wx_query_card_state(지금 클래스·루리그 타입·능력 상실, 카드 정보 창), 3.35: 「コラボライバー」(Duel.GainBarrier 종류 2, MSG_BARRIER 끝 u8, WXDi-CP01), GUARD_COST_SCRIPT(「…捨てる代わりに…してもよい」를 SetCost로, WXDi-CP01-005), label 1 EFFECT_CRUSH_SUBSTITUTE(ライフクロス１枚마다 대신, WXDi-CP01-023), 3.34: 스크립트 상수를 코어가 넣지 않고 script/constant.lua를 읽는다(카드 DB에 constant.lua가 있어야 한다), Duel.LoadScript(오리카 <팩>_constant.lua), 3.33: EVENT_SOUL_ATTACHED(【ソウル】が付いた, WXDi-D07-004), 한 번 쓰는 EFFECT_NO_DAMAGE의 SetOperation(막았을 때, WXDi-D07-007), 3.32: EFFECT_GRANT_LIFEBURST가 SetTarget을 본다(WXEX1-11·WX17-036), 3.31: Duel.GetPaidEna()가 【出】·【自】의 에나 코스트도(SPDi01-24), EFFECT_ABILITY_VETO label 1(상대가 내지 않으면 그 【自】는 아무것도 안 한다, 루리그에도, SPDi43-01), 3.30: MSG_CHOICE(받아들여진 선택을 모든 뷰에), 3.29: EFFECT_NO_DAMAGE_REPLACE(WX26-P2-058)·EFFECT_ASSIST_GROW_UNDER(WX26-P2-049)·EFFECT_TREAT_SIGNI(WX26-P2-084), 3.28: EFFECT_NO_SELF_DOWN_COST(WX26-P1-049), 3.27: EFFECT_REDIRECT_ATTACK(어택 존 바꾸기, WXDi-CP02-TK01A), 배틀 EFFECT_LEAVE_GUARD(label 2), Duel.GainBond(p, cid), Duel.GetUsedCards(p, true), 3.26: wx_set_trace(효과 처리 기록, AI 학습용), 3.25: EFFECT_IGNITION_COST_DOWN, Duel.GetEnaPlacedThisTurn(p, true), 3.24: 【絆】(WX_HINT_BOND·MSG_BOND, Duel.GainBond·GetBonds), 3.23: EFFECT_CRUSH_SWAP·CRUSH_TO_TRASH·NO_REFRESH·ALL_NAMES, EVENT_EFFECT_TO_HAND, EFFECT_NO_BURST의 SetTarget(발동할 때), EFFECT_CANNOT_LOSE의 SetTarget, 카드에 건 EFFECT_NO_ATTACK_NEGATE, EFFECT_NO_PUT_NONHAND 값 2, 3.22: 플레이어가 얻은 【起】(핸들러 없는 IGNITION, 행동의 handle 0), WX_HINT_PILE·Duel.SelectPile, EFFECT_DRAW_LIMIT label PHASE_DRAW, 3.21: EFFECT_REFRESH_LDECK, EFFECT_TREAT_RESONA(aux.IsResona), EVENT_EFFECT_PLAYED, Duel.GetStep·ShuffleLife, Duel.Awaken(c, true)(턴 종료 시까지), 카드에 건 EFFECT_DOUBLE_MINUS 값 3·label 1, SetCost EFFECT_DAMAGE_SUBSTITUTE의 SetTarget, GUARD_COST_ENA_ALT의 SetEnaCost, 3.20: 값 함수가 있는 EFFECT_ASSASSIN(「【アサシン（…）】」), EFFECT_NO_BLOCK, EFFECT_USE_FROM_TRASH, EFFECT_ASSIST_ATTACK, label 장수 EFFECT_DAMAGE_SUBSTITUTE의 SetTarget, GUARD_COST_ANY_HAND의 SetTarget, 3.19: EFFECT_ADD_NAME(「…と同じカード名としても扱う」), EVENT_MAGICBOX_OPENED, EFFECT_NO_ATTACK_NEGATE, EFFECT_CRUSH_SUBSTITUTE, GUARD_COST_ANY_HAND, 3.18: 【マジックボックス】(존의 세트 층, wx_query_magicbox·flags 2048·MSG_MOVE kind 6, Duel.SetMagicBox·GetMagicBox·OpenMagicBox·TrashMagicBox, LOCATION_MAGICBOX), SetCost가 있는 EFFECT_DAMAGE_SUBSTITUTE(「代わりに…してもよい」), EVENT_EFFECT_TO_TRASH, 3.17: 【シュート】 EFFECT_SHOOT·WX_KW_SHOOT, 【リミットアッパー】 Duel.PlaceLimitUpper·HasLimitUpper, EFFECT_LANCER·S_LANCER의 값 함수(「ランサー（…）」), Duel.GainBarrier 음수(잃기), EVENT_PHASE_END+PHASE_ATTACK(「アタックフェイズ終了時」), GUARD_COST_ENA_ALT(가드 카드 대신 에나의 카드), c:IsEnteredThisTurn(p)(p의 효과로 나왔다), Duel.GetLeftFieldThisPhase, 3.16: 피스/クラフト는 루리그 3체 없이 사용, Duel.SameTeam, c:IsTeam() 인자 없음, EFFECT_DOUBLE_MINUS 값 1(모든 내 효과), 3.15: EVENT_COIN_PAID, EFFECT_COIN_USE_LIMIT, 플레이어에 건 EFFECT_DAMAGE_SUBSTITUTE(label = 덱 트래시 장수), 3.14: 스펠/クラフト를 루리그 덱에서 쓴다, Duel.CanPutInstead, EFFECT_ZONE_LOCK의 값 함수, EFFECT_NO_OPP_POWER 값 3(【常】의 ＋만), 겹친 대체는 바니시되는 쪽이 고른다, 0장도 선택 검증, 3.13: EFFECT_NO_UP의 SetOperation(업 직전에 「…ないかぎり」를 묻는다), 리미트가 음수여도 룰 처리가 멈추지 않는다, 3.12: 스크립트 API의 좁은 효과 코드를 범위·값으로 고르는 범용 코드로 합쳤다(EFFECT_MOVE_REDIRECT+aux.REDIRECT, EFFECT_NO_MOVE+NOMOVE_*, EFFECT_SKIP_PHASE, EFFECT_NO_DAMAGE+aux.DAMAGE, EFFECT_ATTACK_COUNT, EFFECT_CANNOT_GUARD·GUARD_COST, EFFECT_NO_OPP_POWER·INVERT_POWER, EFFECT_GAIN_ABILITIES, EFFECT_ADD_PAY_COLOR, EFFECT_NO_BURST, Duel.SetBurstCost). 예전 이름은 없다, 3.11: 스크립트 API EFFECT_UNDER_AS_ENA → EFFECT_PAY_AS_ENA(범위·필터로 고르는 「에나처럼 지불」, 같은 번호), 3.10: MSG_BARRIER·Duel.GainBarrier·GetBarrier(【シグニバリア】·【ルリグバリア】), 3.9: 스크립트 API가 늘었다(EVENT_PUT_UNDER, Duel.GetReasonCard, e:SetOwnerPlayer, Duel.GetPiecesUsedCount, Duel.GetCrushedCount(p, prev), EFFECT_ZONE_LOCK의 ena_cost, EFFECT_SIGNI_ATTACK_ONCE value 1), 3.8: 스크립트 API가 늘었다(EFFECT_UNDER_AS_ENA), 3.7: 존 「lrig_facedown」(kind 15, 루리그 존의 뒷면 카드, 주인만 봄)·스크립트 API가 늘었다(Duel.GetCoinsPaid·GetRevivedCount·PutLrigFaceDown, LOCATION_LRIG_FACEDOWN·LRIGZONE, 그로우가 「次に」 코스트 감소를 쓴다), 3.6: 스크립트 API가 늘었다(EFFECT_ABILITY_VETO, 장의 시그니의 EFFECT_DAMAGE_SUBSTITUTE), 3.5: 스크립트 API가 늘었다(EFFECT_GUARD_TAX·GUARD_BY_THREE·COST_RECOLOR·ATTACK_DECLARE·NO_COIN_GAIN, EVENT_ENA_LEFT, TIMING_PIECE_CUTIN, Duel.SetBurstVeto·PayCoin·HasGainedCoin, Duel.GetCutinSpell(tp)), 3.4: 覚醒状態(flags 128, Duel.Awaken·c:IsAwakened)·【ハスターリク】(markers 4, MSG_MARKER kind 3, Duel.PlaceHastur·GetHastur), 3.3: 스크립트 API가 늘었다(【ソウル】 Duel.Soul·c:GetSoul·GetAttachedGroup·LOCATION_SOUL, EVENT_UNDER_LEFT), 3.2: 스크립트 API가 늘었다(EFFECT_MUST_TARGET, Duel.GetGrowCount·GetDeckTrashedCount, c:IsPreviousUp·IsPreviousFrozen, PutOnField의 존 인자, 루리그 어택 코스트), 3.1: 스크립트 API가 늘었다(조건부 EFFECT_SHADOW, EFFECT_GUARD_ENA, c:GetOriginalLevel·c:IsTeam, EVENT_TARGETED, Duel.ReturnLrig·GetEnaTrashedByOpp 등), 3.0: setcodes, 2.9: 스크립트 API가 늘었다(대체 효과 EFFECT_BANISH_REPLACE, コイン技 무효, EVENT_BATTLE_END·EVENT_BECAME_DOWN 등. 「バトルしたとき」 시점이 바뀌었다), 2.8: 스크립트 API가 늘었다(Duel.Cheer·Flip·CenterGrewThisTurn, EFFECT_MULTI_KEY·SET_BASE_LEVEL/LIMIT, e:SetFlipTo 등). C 함수는 그대로지만 예전 저장소 코어가 새 스크립트를 돌리지 않게, 2.7: 존 「beat」(kind 14, 【ビート】)·wx_player_info.subscribers, 2.1: wx_add_deck_prints, wx_card_info.print, 2.2: WX_KW_S_LANCER, 2.3: wx_query_granted, 2.4: WX_ACT_RESONA·WX_HINT_RESONA, 2.5: wx_query_attached·flags 256·WX_KW_TRIPLE_CRUSH·wx_query_set, 2.6: wx_query_seed·flags 1024·MSG_MOVE kind 5 */

/* 코어를 DLL로 빌드할 때 내보낸다(정적 링크·프레임의 불러오기 쪽에서는 비어 있다) */
#if defined(_WIN32) && defined(WX_BUILD_DLL)
#define WX_API __declspec(dllexport)
#elif defined(WX_BUILD_DLL)
#define WX_API __attribute__((visibility("default")))
#else
#define WX_API
#endif

/* (major << 16) | minor */
WX_API uint32_t wx_api_version(void);
/* 이 코어가 쓰는 메시지·응답 스키마(WX_SCHEMA_VERSION) */
WX_API uint32_t wx_schema_version(void);

/* 결과 */
#define WX_OK 0
#define WX_ERR_VERSION 1
#define WX_ERR_ARGS 2
#define WX_ERR_STATE 3
#define WX_ERR_INVALID 4  /* 응답 거부(MSG_RETRY가 나간다) */
#define WX_ERR_TEST_MODE 5

/* wx_process */
#define WX_CONTINUE 0
#define WX_NEED_RESPONSE 1
#define WX_END 2

/* 뷰 */
#define WX_VIEW_P1 0
#define WX_VIEW_P2 1
#define WX_VIEW_SPECTATOR 2  /* 공개 정보만 */
#define WX_VIEW_ALL 3        /* 전부(리플레이, 전체 공개 관전) */

/* 대전 플래그 */
#define WX_FLAG_TEST_MODE 0x1
#define WX_FLAG_ALWAYS_ASK 0x2

/* 메시지 종류 */
#define WX_MSG_START 1
#define WX_MSG_ZONES 2
#define WX_MSG_NEW_TURN 3
#define WX_MSG_NEW_PHASE 4
#define WX_MSG_MOVE 5
#define WX_MSG_SHUFFLE 6
#define WX_MSG_FLAGS 7
#define WX_MSG_REVEAL 8
#define WX_MSG_ATTACK 9
#define WX_MSG_BATTLE 10
#define WX_MSG_DAMAGE 11
#define WX_MSG_REFRESH 12
#define WX_MSG_TRIGGER 13
#define WX_MSG_REQUEST 14
#define WX_MSG_WAITING 15
#define WX_MSG_RETRY 16
#define WX_MSG_WIN 17
#define WX_MSG_RESET 18
#define WX_MSG_COIN 19
#define WX_MSG_MARKER 20
#define WX_MSG_SUBSCRIBERS 21
#define WX_MSG_BARRIER 22
#define WX_MSG_BOND 23
#define WX_MSG_CHOICE 24  /* 3.30: 받아들여진 선택(모드·대상·선언 등). 아래 설명 */
/* MSG_CHOICE: u8 고른 플레이어, u8 요청 종류(WX_REQ_*), u32 힌트, u32 출처 handle, u32 출처 설명 번호, u16 n,
 * 고른 것마다 u32 값(카드 고르기면 handle, 그 뷰가 지금 모르는 카드면 0. 예/아니오는 0·1, 선택지 고르기는 그 값) + u32 설명 번호(선택지 문장, 없으면 0).
 * 취소할 수 있는 사용 선언·코스트 선택은 확정될 때 보내고, 취소되면 보내지 않는다 */

/* 요청 힌트(MSG_REQUEST hint): 무엇을 고르는 요청인가 */
#define WX_HINT_NONE 0
#define WX_HINT_MULLIGAN 1
#define WX_HINT_START_LRIG 2
#define WX_HINT_CENTER_LRIG 3
#define WX_HINT_ENA_CHARGE 4
#define WX_HINT_GROW 5
#define WX_HINT_PAY_ENA 6
#define WX_HINT_MAIN 7
#define WX_HINT_REMOVE 8
#define WX_HINT_ATTACK_SIGNI 9
#define WX_HINT_ATTACK_LRIG 10
#define WX_HINT_GUARD 11
#define WX_HINT_DISCARD 12
#define WX_HINT_TRIGGER_ORDER 13
#define WX_HINT_USE_TRIGGER 14
#define WX_HINT_LIFEBURST 15
#define WX_HINT_RULE_TRASH 16
#define WX_HINT_SCRIPT 17
#define WX_HINT_PRE_ATTACK 18
#define WX_HINT_DEFENSE 19
#define WX_HINT_CUTIN 20
#define WX_HINT_TARGET 21
#define WX_HINT_MODE 22
#define WX_HINT_SELECT 23
#define WX_HINT_ZONE 24
#define WX_HINT_EXCEED 25
#define WX_HINT_ENCORE 26
#define WX_HINT_DECLARE 27
#define WX_HINT_ORDER 28
#define WX_HINT_BET 29
#define WX_HINT_RESONA 30
#define WX_HINT_TRAP 31
#define WX_HINT_ANNOUNCE 32 /* 카드명 선언: 선택지 값 = 제안할 cid. 있는 카드의 cid면 다른 값도 된다 */
#define WX_HINT_PILE 33 /* 두 묶음 중 하나: 선택지 값 = 장수 * 2 + 묶음 번호(0·1). 3.22 */
/* 응답 거부 사유(MSG_RETRY). 화면 문장은 lang/<언어>/strings.conf의 「!retry 번호 문장」(%d = arg) */
#define WX_RETRY_NO_CANCEL 1  /* 취소할 수 없는 선택 */
#define WX_RETRY_COUNT 2  /* 개수가 맞지 않음 */
#define WX_RETRY_NOT_OPTION 3  /* 후보에 없는 선택 */
#define WX_RETRY_TWICE 4  /* 같은 것을 두 번 고름 */
#define WX_RETRY_START_LRIG_COUNT 5  /* 시작 루리그는 1장 또는 3장 */
#define WX_RETRY_NO_CENTER 6  /* 센터가 될 루리그가 없음 */
#define WX_RETRY_AS_ENA_LIMIT 7  /* 에나처럼 낼 수 있는 카드는 한 턴에 정해진 장수까지만 낸다 */
#define WX_RETRY_ENA_COLOR 8  /* 고른 에나가 비용 색과 맞지 않음 */
#define WX_RETRY_EXTRA_COST 9  /* 추가 코스트를 낼 수 없음 */
#define WX_RETRY_GUARD_BY_THREE 10  /* 가드 아이콘 카드 1장 또는 패 3장이 가드 1번 */
#define WX_RETRY_GUARD_PER 11  /* 가드 한 번에 %d장을 버려야 함 */
#define WX_RETRY_GUARD_CARD 12  /* 그 카드로는 가드할 수 없음 */
#define WX_RETRY_EXCEED 13  /* 엑시드 조건에 맞지 않는 카드 */
#define WX_RETRY_RISE 14  /* ライズ 조건에 맞지 않는 조합 */
#define WX_RETRY_LIMIT 15  /* 리미트를 넘는다 */
#define WX_RETRY_CHECK_ERROR 16  /* 선택 검증 오류 */
#define WX_RETRY_CHECK 17  /* 카드 조건에 맞지 않는 조합 */
#define WX_RETRY_MUST_TARGET 18  /* 가능하면 대상으로 해야 하는 시그니 */
#define WX_RETRY_BAD_HANDLE 19  /* 모르는 카드 handle */
#define WX_RETRY_RESONA_COUNT 20  /* 출현 조건 장수가 맞지 않음 */
#define WX_RETRY_RESONA_CARD 21  /* 출현 조건에 맞지 않는 카드 */
#define WX_RETRY_RESONA_GROUP 22  /* 출현 조건에 맞지 않는 조합 */
#define WX_RETRY_RESONA_LEVEL 23  /* 루리그 레벨보다 높음 */
#define WX_RETRY_RESONA_LIMIT_COND 24  /* 한정 조건 */
#define WX_RETRY_RESONA_LIMIT 25  /* 리미트를 넘음 */
#define WX_RETRY_RESONA_ZONE 26  /* 놓을 시그니 존이 없음 */

#define WX_HINT_BOND 34 /* 絆を獲得する: 선택지 값 = 선언할 수 있는 cid(그 밖은 거부). 3.24 */
#define WX_HINT_REARRANGE 36 /* 「配置し直す」: 옮길 시그니 하나를 고른다(0장이면 끝). 옮길 때마다 다시 묻는다. 3.45 */
#define WX_HINT_CLASS 35 /* クラス１つを宣言する: 선택지 값 = 클래스 코드(系統 << 16 | 種族. 系統 0이면 種族만 「＜天使＞」). 3.37 */

/* 페이즈(MSG_NEW_PHASE) */
#define WX_PHASE_UP 0x01
#define WX_PHASE_DRAW 0x02
#define WX_PHASE_ENA 0x04
#define WX_PHASE_GROW 0x08
#define WX_PHASE_MAIN 0x10
#define WX_PHASE_ATTACK 0x20
#define WX_PHASE_END 0x40

/* 행동 종류(SELECT_ACTION 선택지 kind) */
#define WX_ACT_END 0
#define WX_ACT_PLAY_SIGNI 1
#define WX_ACT_REMOVE 2
#define WX_ACT_USE 3
#define WX_ACT_ABILITY 4
#define WX_ACT_GROW 5
#define WX_ACT_KEY 6
#define WX_ACT_RESONA 7

/* 요청 종류(MSG_REQUEST type) */
#define WX_REQ_YES_NO 0
#define WX_REQ_SELECT_CARDS 1
#define WX_REQ_SELECT_OPTION 2
#define WX_REQ_SELECT_ACTION 3

/* 카드 데이터. 문자열 목록은 '\n'으로 잇는다. 포인터는 콜백이 끝날 때까지만 유효하면 된다.
   클래스는 코드(系統 ID << 16 | 種族 ID), 루리그 타입·한정 조건은 루리그 타입 ID. ID는 카드 DB의 classes 표 */
typedef struct wx_card_data {
  uint32_t cid;
  uint32_t alias;
  uint32_t type;
  uint8_t color;
  int32_t level;
  int32_t limit;
  int32_t limit_cost; /* 사용 리미트: 시그니를 낼 때 레벨 대신 리미트 합계에 더하는 값. 0 = 레벨 */
  int32_t power;
  const uint32_t* classes;
  size_t n_classes;
  const uint32_t* lrig_types;
  size_t n_lrig_types;
  const uint32_t* limit_cond;
  size_t n_limit_cond;
  const char* cost_ena; /* 루리그·어시스트 루리그는 그로우 코스트, 나머지는 사용 코스트 */
  uint8_t guard;
  uint8_t life_burst;
  uint32_t timing; /* 사용 타이밍 비트: 1 메인, 2 어택, 4 스펠 컷인 */
  const char* teams;
  int32_t coin;       /* 코인 아이콘 */
  uint32_t cost_coin; /* 코인 코스트 */
  const uint32_t* setcodes; /* 「カード名に《X》を含む」 카드군 코드(유프로의 SetCard. classes 표 kind 3) */
  size_t n_setcodes;
} wx_card_data;

/* 성공하면 1. 코어는 파일을 직접 열지 않고 이 콜백들로만 데이터를 받는다. */
typedef int (*wx_card_reader)(void* user, uint32_t cid, wx_card_data* out);
/* name 예: "c123.lua". 돌려준 버퍼는 콜백이 끝날 때까지만 유효하면 된다. 없으면 NULL */
typedef const char* (*wx_script_reader)(void* user, const char* name, size_t* len);
typedef void (*wx_log_handler)(void* user, const char* msg);

typedef struct wx_duel_options {
  uint32_t schema_version; /* WX_SCHEMA_VERSION */
  uint64_t seed;
  uint32_t flags;          /* WX_FLAG_* */
  uint8_t first_player;    /* 0, 1, 0xFF = 코어 PRNG로 */
  wx_card_reader card_reader;
  wx_script_reader script_reader;
  wx_log_handler log_handler;
  void* user;
} wx_duel_options;

typedef struct wx_duel wx_duel;

WX_API int wx_create_duel(const wx_duel_options* opt, wx_duel** out);
WX_API void wx_destroy_duel(wx_duel* duel);

WX_API int wx_add_deck(wx_duel* duel, uint8_t player, const uint32_t* main, size_t n_main, const uint32_t* lrig,
                size_t n_lrig);
/* wx_add_deck + 장마다 판본(카드 DB prints.idx, 1부터). prints가 NULL이면 모두 1. 판본은 화면용이고 룰과 무관하다 */
WX_API int wx_add_deck_prints(wx_duel* duel, uint8_t player, const uint32_t* main, const uint16_t* main_prints,
                              size_t n_main, const uint32_t* lrig, const uint16_t* lrig_prints, size_t n_lrig);
WX_API int wx_start(wx_duel* duel);
WX_API int wx_process(wx_duel* duel);

/* 쌓인 메시지 바이트 수를 돌려준다. buf가 있고 cap이 충분하면 복사하고 비운다. */
WX_API size_t wx_get_messages(wx_duel* duel, uint8_t view, uint8_t* buf, size_t cap);

WX_API int wx_set_response(wx_duel* duel, const uint32_t* picks, size_t n);
/* 확정 전 선택(cancelable)을 취소한다. 아무 상태도 바뀌지 않은 채 행동 선택으로 돌아간다 */
WX_API int wx_cancel(wx_duel* duel);
/* 3.42: player가 진다(언제든, 요청 중이 아니어도). reason은 MSG_WIN에 실린다. 이미 끝났으면 WX_ERR_STATE */
#define WX_WIN_RULE 0
#define WX_WIN_SURRENDER 1
#define WX_WIN_TIMEOUT 2
#define WX_WIN_DISCONNECT 3
WX_API int wx_surrender(wx_duel* duel, uint8_t player, uint8_t reason);

/* ── 상태 조회(읽기 전용) ──
 * 프레임은 메시지로 사건을 받고, 화면은 이 조회로 그린다(재접속·관전 중간 입장도 같은 길).
 * 모두 뷰를 받는다. 그 뷰가 모르는 카드는 cid와 값이 0이다. */

/* 키워드·속성 비트(wx_card_info.keywords) */
#define WX_KW_LANCER 0x1
#define WX_KW_DOUBLE_CRUSH 0x2
#define WX_KW_ASSASSIN 0x4
#define WX_KW_CANNOT_ATTACK 0x8
#define WX_KW_GUARD 0x10
#define WX_KW_LIFE_BURST 0x20
#define WX_KW_S_LANCER 0x40
#define WX_KW_TRIPLE_CRUSH 0x80
#define WX_KW_SHOOT 0x100

typedef struct wx_card_info {
  uint32_t handle;
  uint32_t cid;        /* 지금 텍스트(복사 반영). 모르면 0 */
  uint8_t known;       /* 이 뷰가 카드를 아는가 */
  uint8_t owner, controller;
  uint8_t face_up;
  uint16_t zone;       /* 아래 카드·붙은 카드면 호스트의 존 */
  uint32_t host;       /* 아래·붙은 카드면 호스트 handle, 아니면 0 */
  uint32_t flags;      /* 1 다운, 2 동결, 16 ドライブ状態, 128 覚醒状態, 256 붙은 카드(아래 카드가 아니다), 512 【トラップ】(존의 세트 층), 1024 【シード】, 2048 【マジックボックス】 */
  uint32_t type;       /* 카드 종류 비트 */
  uint8_t color;
  int32_t level, limit, power; /* 효과를 반영한 현재 값 */
  uint32_t keywords;   /* WX_KW_* */
  uint16_t n_under, n_attached;
  uint16_t print;      /* 판본(덱에서 정한 것, 1부터). 모르면 0 */
} wx_card_info;

typedef struct wx_player_info {
  uint32_t coins;
  int32_t hand_limit;
  uint32_t refreshes_this_turn;
  uint32_t subscribers; /* 登録者数(만 명 단위) */
} wx_player_info;

typedef struct wx_game_info {
  uint8_t turn_player;
  uint32_t turn_count;
  uint32_t phase;      /* PHASE 비트(메시지 MSG_NEW_PHASE와 같다) */
  uint8_t ended;
  uint8_t winner;      /* 0xFF = 없음 */
} wx_game_info;

WX_API int wx_query_card(wx_duel* duel, uint8_t view, uint32_t handle, wx_card_info* out);
/* 존 안의 카드 handle(아래 → 위). 개수를 돌려준다. buf가 있으면 cap까지 채운다 */
WX_API size_t wx_query_zone(wx_duel* duel, uint8_t view, uint16_t zone, uint32_t* buf, size_t cap);
/* 장 위 카드의 아래 카드 handle(아래 → 위) */
WX_API size_t wx_query_under(wx_duel* duel, uint8_t view, uint32_t handle, uint32_t* buf, size_t cap);
/* 존의 세트 층 카드(【トラップ】) handle. 없으면 0 */
WX_API uint32_t wx_query_set(wx_duel* duel, uint16_t zone);
/* 존의 【シード】 handle. 없으면 0(API 2.6) */
WX_API uint32_t wx_query_seed(wx_duel* duel, uint16_t zone);
WX_API uint32_t wx_query_magicbox(wx_duel* duel, uint16_t zone);  /* 3.18: 그 존의 【マジックボックス】 handle(없으면 0) */
/* 3.39: 그 존의 뒷면 층 전부(층 번호 순). 층 0 【トラップ】, 1 【シード】, 2 【マジックボックス】, 3 효과로 뒷면이 된 카드, 100~ 오리카.
   layers·handles에 cap개까지 쓰고 전체 수를 돌려준다. 3번 이후 층은 MSG_MOVE kind 7(host 자리가 층 번호), 카드 flags 8192 */
WX_API size_t wx_query_layers(wx_duel* duel, uint16_t zone, uint32_t* layers, uint32_t* handles, size_t cap);
/* 장 위 카드에 붙은 카드 handle(【アクセ】 등) */
WX_API size_t wx_query_attached(wx_duel* duel, uint8_t view, uint32_t handle, uint32_t* buf, size_t cap);

/* 카드가 지금 가진 능력 중 부여된 것(「…を得る」). 인쇄 능력은 들어 있지 않다 */
typedef struct wx_granted_info {
  uint32_t desc;        /* 효과 설명 번호(문장). 0 = 없음 */
  uint32_t keyword;     /* 키워드 부여면 WX_KW_* 비트, 아니면 0 */
  uint32_t source_cid;  /* 부여한 카드(인쇄 cid). 모르면 0 */
} wx_granted_info;
/* 개수를 돌려준다. 이 뷰가 모르는 카드면 0 */
WX_API size_t wx_query_granted(wx_duel* duel, uint8_t view, uint32_t handle, wx_granted_info* buf, size_t cap);
/* 3.46: 그 존에 지금 걸린 효과(「シグニゾーン１つを指定する」로 고른 존에 그 능력이 등록한 지속 효과). 공개 정보라 뷰가 없다.
   desc = 효과를 만든 능력의 설명 번호, source_cid = 그 카드. 같은 능력이 만든 효과는 하나로 센다. 개수를 돌려준다 */
WX_API size_t wx_query_zone_effects(wx_duel* duel, uint16_t zone, wx_granted_info* buf, size_t cap);
/* 카드의 지금 상태 중 wx_card_info에 없는 것(3.36, 카드 정보 창에서 인쇄 값과 비교해 보여 준다) */
typedef struct wx_card_state {
  uint32_t flags;          /* 1 인쇄 능력 중 잃은 것이 있다, 2 인쇄 능력을 모두 잃었다, 4 모든 클래스를 가진다 */
  uint32_t n_classes;      /* 지금 클래스(系統×65536+種族, 카드 DB의 class와 같은 값), 8개까지 */
  uint32_t classes[8];
  uint32_t n_lrig_types;   /* 지금 루리그 타입 ID, 8개까지 */
  uint32_t lrig_types[8];
} wx_card_state;
/* 이 뷰가 모르는 카드면 WX_ERR_INVALID */
WX_API int wx_query_card_state(wx_duel* duel, uint8_t view, uint32_t handle, wx_card_state* out);
WX_API int wx_query_player(wx_duel* duel, uint8_t player, wx_player_info* out);
WX_API int wx_query_game(wx_duel* duel, wx_game_info* out);
/* 존 정보(MSG_ZONES와 같다). 존 수를 돌려준다 */
WX_API size_t wx_zone_count(wx_duel* duel);
/* 그 존의 이름(널 종료), 주인, 【ゲート】 */
/* markers: 존 표식 비트(1 ゲート, 2 ウィルス, 4 ハスターリク) */
WX_API int wx_query_zone_info(wx_duel* duel, uint16_t zone, char* name, size_t cap, uint8_t* owner, uint8_t* markers);

/* 3.26: 효과 처리 기록(AI 학습의 행동 태그, docs/ai-phase-b.md 3-2). 처리 중인 효과의 스크립트가 카드에 무엇을 했는지
 * 부를 때마다 알린다(대체 효과가 끼기 전, 스크립트가 부른 그대로). 대전 결과는 바뀌지 않는다. handler가 NULL이면 끈다 */
typedef struct wx_trace {
  uint32_t desc;     /* 처리 중인 효과의 설명 번호(그 효과가 낸 요청의 source_desc와 같다) */
  const char* func;  /* 스크립트가 부른 것: "Banish", "SendToHand" 등 Duel 함수 이름, 카드에 건 효과는 "UpdatePower"(value = 증감)·"SetPower"·"RegisterEffect"(code) */
  uint32_t handle;   /* 그 카드(카드가 없는 함수면 0) */
  uint32_t cid;
  uint32_t code;     /* 카드에 건 효과의 코드. 그 밖에는 0 */
  int32_t value;     /* 카드에 건 효과의 값(값 함수면 0) */
} wx_trace;
typedef void (*wx_trace_handler)(void* user, const wx_trace* t);
WX_API void wx_set_trace(wx_duel* duel, wx_trace_handler handler, void* user);

/* 메시지 하나(size 필드부터)를 사람이 읽는 한 줄로. 필요한 길이(끝의 0 제외)를 돌려준다. */
WX_API size_t wx_dump_message(const uint8_t* msg, size_t len, char* out, size_t cap);

/* 테스트 모드(WX_FLAG_TEST_MODE가 없으면 WX_ERR_TEST_MODE) */
WX_API int wx_test_add_card(wx_duel* duel, uint32_t cid, uint8_t owner, uint16_t zone, uint32_t* handle);
WX_API int wx_test_begin(wx_duel* duel, uint8_t turn_player, uint32_t phase, int first_turn);
/* 카드를 그 존으로 바로 옮긴다(이벤트 없음). 라이프·에나 개수도 이것과 wx_test_add_card로 맞춘다.
 * bottom이면 맨 아래. 옮긴 뒤 handle이 바뀔 수 있다 */
WX_API int wx_test_move_card(wx_duel* duel, uint32_t handle, uint16_t zone, int bottom, uint32_t* new_handle);
/* 파워를 그 값으로 만드는 효과를 건다(해제 없음). 값을 직접 바꾸지 않고 효과로 등록한다 */
WX_API int wx_test_set_power(wx_duel* duel, uint32_t handle, int32_t power);
/* 마지막 응답(확정·취소)을 되돌린다. 그 요청을 다시 기다리는 상태가 되고, 모든 뷰에 MSG_RESET부터
 * 다시 보낸다. 아직 꺼내지 않은 메시지는 버려진다. 되돌릴 응답이 없으면 WX_ERR_STATE */
WX_API int wx_test_undo(wx_duel* duel);

#ifdef __cplusplus
}
#endif

#endif
