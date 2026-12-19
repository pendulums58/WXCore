#pragma once
#include <deque>
#include <string>
#include <unordered_set>
#include <utility>
#include <vector>

#include "common.h"

namespace wx {

using EffectId = uint32_t;
constexpr EffectId kNoEffect = 0;

// 효과 타입(유프로식). SINGLE/FIELD만 있고 발동 플래그가 없으면 지속 효과다.
enum EffectType : uint32_t {
  EFFECT_TYPE_SINGLE = 0x1,
  EFFECT_TYPE_FIELD = 0x2,
  EFFECT_TYPE_ACTIVATE = 0x10,   // 아츠·스펠·피스
  EFFECT_TYPE_IGNITION = 0x40,   // 【起】
  EFFECT_TYPE_TRIGGER_O = 0x80,  // 【自】 임의
  EFFECT_TYPE_TRIGGER_F = 0x200, // 【自】 강제
  EFFECT_TYPE_LIFEBURST = 0x400,
  EFFECT_TYPE_TRAP = 0x800,       // 【トラップアイコン】
};
constexpr uint32_t kActionTypes = EFFECT_TYPE_ACTIVATE | EFFECT_TYPE_IGNITION | EFFECT_TYPE_TRIGGER_O |
                                  EFFECT_TYPE_TRIGGER_F | EFFECT_TYPE_LIFEBURST | EFFECT_TYPE_TRAP;

// 효과 코드. 지속 효과는 코드가 정하는 레이어에서 적용된다(설계: 레이어).
enum EffectCode : uint32_t {
  // 레이어 1: 정체·복사
  EFFECT_COPY = 1,  // value = cid. 그 카드와 같은 카드가 된다
  // 레이어 2: 특성
  EFFECT_CHANGE_COLOR = 100,
  EFFECT_ADD_COLOR = 101,
  EFFECT_ADD_CLASS = 102,  // value = 클래스 코드(aux.Class(sys, race))
  EFFECT_CHANGE_LEVEL = 103,
  EFFECT_UPDATE_LEVEL = 104,
  EFFECT_UPDATE_LIMIT = 105,
  // 레이어 3: 능력 획득·상실
  EFFECT_LOSE_ABILITY = 200,
  // 레이어 4·5: 파워
  EFFECT_SET_POWER = 300,
  EFFECT_UPDATE_POWER = 301,
  EFFECT_SET_BASE_POWER = 302,  // 「基本パワーは…になる」: 인쇄 파워를 바꾼다. SET_POWER·UPDATE_POWER보다 먼저
  // 억제(何もしない). 코어 내부용 — 스크립트는 Duel 함수로 만든다
  EFFECT_SUPPRESS = 400,

  EFFECT_MULTI_ENA = 500,  // 【マルチエナ】: 에나 지불 때 모든 색(range = LOCATION_ENA)

  // 키워드 능력(용어집). 인쇄하거나 「得る」로 부여한다
  EFFECT_LANCER = 600,        // 【ランサー】: 배틀로 시그니를 바니시하면 라이프 클로스 1장 크러시(트리거)
  EFFECT_TRIPLE_CRUSH = 606,  // 【トリプルクラッシュ】: 어택 데미지로 3장 크러시
  EFFECT_DOUBLE_CRUSH = 601,  // 【ダブルクラッシュ】: 어택 데미지로 2장 크러시
  EFFECT_ASSASSIN = 602,      // 【アサシン】: 정면 시그니가 없는 것처럼 데미지
  EFFECT_S_LANCER = 603,      // 【Ｓランサー】: 【ランサー】와 같고, 라이프 클로스가 없으면 대신 데미지. 둘 다 있으면 이쪽 1번(용어집: Sランサー)
  EFFECT_SHOOT = 607,         // 【シュート】: 이 시그니와의 배틀로 바니시되는 상대 시그니는 에나 대신 트래시(WX24-P1-039 FAQ 1·2. 바니시는 한 것)

  // 「…は以下の能力を得る」(FIELD, 동적). SetLabelObject의 효과를 대상마다 복제해 부여한다
  EFFECT_GRANT = 700,

  EFFECT_CANNOT_ATTACK = 800,       // 「アタックできない」
  EFFECT_UPDATE_HAND_LIMIT = 801,   // 손패 상한 ±(FIELD, SetTargetRange(1,0)=자기, (0,1)=상대. WDK09-009 FAQ 1)
  // 「【ガード】ができない」: FIELD를 플레이어에. SetTarget(e, c) = 가드에 못 쓰는 카드(예: 레벨 1 시그니), 없으면 가드 자체를 못 한다. 예전 NO_GUARD(817)를 합쳤다
  EFFECT_CANNOT_GUARD = 802,
  EFFECT_CANNOT_CRUSH = 805,        // 「ライフクロスはクラッシュされない」(플레이어 효과). 어택·효과 모두(WD06-008 FAQ 1)
  EFFECT_MUST_ATTACK = 806,         // 「可能ならばアタックしなければならない」: 시그니 어택 스텝에 어택할 수 있으면 끝낼 수 없다(WD07-004 FAQ 1)
  EFFECT_MUST_FRONT = 807,          // 「対戦相手がシグニを配置する場合、可能ならばこのシグニの正面に」(시그니 자신의 키워드형). 여럿이면 놓는 쪽이 고른다(WD07-009 FAQ 1)
  EFFECT_FREE_IGNITION = 808,       // 「次にそれの【起】能力を使用する場合、その能力の使用コストは《黒×0》になる」: 다음 【起】 한 번 코스트 없음(WD08-001)
  // 레조나의 출현 조건(용어집: 出現条件. 코스트도 효과도 아니다). SINGLE, range = LOCATION_LDECK.
  // value = 트래시에 둘 장수(label > 0이면 label~value장), check_ref = 고른 조합 (g) → bool, target_self = 그 카드를 고르는 위치, target_ref = (e,c) 필터, timing = TIMING_*
  EFFECT_RESONA = 809,
  // 크로스 조건(용어집: クロス条件). SINGLE. value = 짝의 cid(동명이 갈리면 대표 cid), label = CROSS_*. 여러 개면 「か」
  EFFECT_CROSS = 810,
  // 「…の効果を受けない」(용어집: 効果を受けない). value = (e, 출처 카드, 출처 플레이어) → bool. 파워·텍스트·색 등의 변경, 이동, 상태 변경을 막는다
  EFFECT_IMMUNE = 811,
  // 「…フェイズ / …ステップをスキップする」: FIELD를 플레이어에(SetTargetRange(1,0)=자기, (0,1)=상대). value = PHASE_*·STEP_* 비트(합칠 수 있다).
  //   예전 SKIP_GROW(834)·SKIP_ENA(813)·SKIP_MAIN(887)·SKIP_ATTACK_PHASE(888)·SKIP_SIGNI_ATTACK(855)·SKIP_LRIG_ATTACK(856)를 합쳤다
  EFFECT_SKIP_PHASE = 834,
  EFFECT_SIGNI_LIMIT = 837,
  EFFECT_IGNORE_LIMIT = 844,     // 「あなたが使用するアーツとスペルの限定条件は無視される」(플레이어에)
  EFFECT_NO_HAND_ADD = 845,      // 「自分のターンの間、グロウフェイズとドローフェイズ以外でカードを引いたり手札に加えることができない」(플레이어에)
  // 「対戦相手の効果によって、…パワーは増減しない」: 플레이어에(모든 시그니) 또는 카드에(그 카드, value+4 = 컨트롤러 자신의 것). value 0 = 증감, 1 = 감소만, 2 = 증가만,
  //   3 = 【常】 능력이 주는 증가만(「対戦相手の【常】能力の効果によって、シグニのパワーは＋されない」).
  //   예전 NO_OPP_POWER_CARD(861)를 합쳤다
  EFFECT_NO_OPP_POWER = 846,
  EFFECT_REVEAL_PLUS = 848,  // 「このターン、…デッキの上から特定の値の枚数のカードを公開する場合、代わりに１枚多く公開してもよい」(플레이어에. aux.RevealCount)
  EFFECT_NO_DOWN_BY_OPP = 865,     // 「対戦相手の効果によってダウンしない」(카드에)
  EFFECT_SHADOW = 867,             // 【シャドウ】「対戦相手によって対象にされない」(카드에)
  EFFECT_ATTACK_ZONE = 868,        // 「正面以外の対戦相手のシグニゾーンにもアタックできる」(카드에. value 1이면 정면의 1つ隣만)
  EFFECT_IGNITION_COST_UP = 873,   // 루리그의 【起】 사용 코스트가 ena_cost만큼 늘어난다(플레이어에)
  EFFECT_LOSE_KEYWORD = 876,       // 「…を失い、それらを新たに得られない」: value의 키워드(EFFECT_ASSASSIN 등)를 갖지 않는다(SP27-016)
  EFFECT_NO_ENA_PAY = 877,         // 「１以上のエナコストを支払えない」(플레이어에. SPK01-10): 에나가 없는 것처럼 본다
  EFFECT_MULTI_DAMAGE = 878,       // 「自身のアタックによってダメージを３回与える」(루리그에, value = 횟수. WXK01-004)
  EFFECT_DRAW_PHASE_DOUBLE = 879,  // 「ドローフェイズにカードを１枚引く場合、代わりに２枚引く」(플레이어에. WXK01-002)
  EFFECT_DRIVE_ATTACK = 880,       // 「このルリグはドライブ状態でもアタックできる」(루리그에 SINGLE. WXEX2-11)
  // 「このカードの下にある / ルリグトラッシュにある…の…能力を得る(持つ)」(SINGLE, range = 가진 쪽이 있어야 하는 곳, 기본 루리그 존).
  // SetTargetRange(LOCATION_UNDER 또는 LOCATION_LTRASH, 0) = 가져오는 곳(기본 아래), value = 능력 분류(ABILITY_*, 0이면 【起】),
  // SetTarget = 가져오는 카드 필터 (e,c), label 1이면 한정 조건도(WX21-024). 예전 LTRASH_IGNITION(843)·UNDER_IGNITION(859)·UNDER_ABILITY
  EFFECT_GAIN_ABILITIES = 881,
  // 「あなたはキーを好きな枚数場に出すことができる」(FIELD를 플레이어에. WXK03-003A). value = 최대 장수(0 = 몇 장이든. 「２枚まで」 WXK02-004).
  // 넘거나 없어지면 룰 처리로 그 장수만 남긴다(FAQ 5)
  EFFECT_MULTI_KEY = 882,
  // 「基本レベルと基本リミットは…になる」(WXK03-003A). 인쇄된 값 대신 이 값을 바탕으로 하고, 다른 수정은 그 위에. 여럿이면 나중 것
  EFFECT_SET_BASE_LEVEL = 883,
  EFFECT_SET_BASE_LIMIT = 884,
  // 「能力を新たに得られない」(용어집): 효과로 능력을 얻지 못한다. 계속 주어지는 것(【常】·「この間」의 부여)은 결과적으로 잃고,
  // 한 번 준 것(「ターン終了時まで…を得る」)은 이 효과보다 먼저 얻었으면 남는다. 텍스트 변경이 아니라 「効果を受けない」로 막지 못한다.
  // value 1 = 「対戦相手の効果によって」(그 카드 컨트롤러의 상대가 만든 효과로만)
  EFFECT_NO_GAIN_ABILITY = 885,
  // 「対戦相手の効果によって能力を失わない」(value 1 = 상대 효과로만. 0 = 어느 효과로도)
  EFFECT_NO_LOSE_ABILITY = 886,
  // 「カードを合計Ｎ枚までしか引けない」(FIELD를 플레이어에, value = 이 턴에 뽑을 수 있는 장수. 드로 페이즈·효과 모두)
  EFFECT_DRAW_LIMIT = 889,
  // 「…に移動しない」「バニッシュされない」: FIELD/SINGLE로 카드에. value(e, c, to_loc, reason, rp) → true면 그 이동은 일어나지 않는다.
  //   모든 이동(효과·배틀·룰·코스트, 바니시면 reason에 REASON_BANISH)에 묻는다. value가 없으면 효과 이동만 막는다.
  //   EFFECT_FLAG_NEXT_USE면 한 번 막고 사라진다. 예전 CANNOT_BANISH(803)·NO_BOUNCE(864)·BANISH_ONCE(869)·NO_SELF_TRASH(849)를 합쳤다(aux.NOMOVE)
  EFFECT_NO_MOVE = 890,
  EFFECT_NO_UP = 891,              // 「アップしない」(카드에. 업 페이즈·효과 모두). value 1 = 「アップフェイズにアップしない」(업 페이즈만, WX19-077). SetOperation이 있으면 업 페이즈에 업하기 직전에 그 처리(「…ないかぎり」)를 하고, 피했으면(label 1) 효과를 지운다(WXDi-P13-075)
  EFFECT_NO_ENCORE_BET = 892,      // 「アンコールとベットをできない」(FIELD를 플레이어에)
  EFFECT_NO_PUT_NONHAND = 893,     // 「自身の効果によって手札以外からシグニを場に出せない」(FIELD를 플레이어에)
  EFFECT_GROW_ONLY = 894,          // 「このルリグは…にしかグロウできない」(SINGLE, target_ref = (e, 다음 루리그))
  EFFECT_CRUSH_LIMIT = 895,       // 「ライフクロスは１ターンに１枚までしかクラッシュされない」(FIELD를 플레이어에, value = 장수)
  // 「…のライフバーストは発動しない」: 크러시하는 카드에(SINGLE·FIELD, 그 카드가 크러시한 것. WX16-067) 또는 라이프 클로스의 주인에(플레이어).
  //   EFFECT_FLAG_NEXT_USE = 「次にクラッシュされる…」(한 장, WXEX1-72). 예전 NO_BURST_CRUSH(896)·NEXT_CRUSH_NO_BURST(902)
  EFFECT_NO_BURST = 896,
  // 한 장으로 여러 기호를 낸다. value = 색 | 최소 << 8 | 최대 << 12 | 《無》 가능 << 16.
  // 에나 존 카드에 걸면 「…を支払う際、代わりにエナゾーンから…トラッシュに置いてもよい」(WX09-032),
  // 에나 존 밖의 카드에 SINGLE로 걸면 그 카드가 지불 수단이 된다(WXK02-023: 키 → 루리그 트래시)
  EFFECT_PAY_MULTI = 898,
  EFFECT_PAY_COLORED_ONLY = 899,  // 「無色のカードでエナコストを支払えず」(플레이어에, WXK07-001)
  EFFECT_COIN_COST_ZERO = 900,    // 「このキーを場に出すためのコストは《コインアイコン×0》になる」(SINGLE, 루리그 덱에서. WXK10-015)
  EFFECT_ACCE_LIMIT = 903,         // 「このシグニには２枚まで / 好きな枚数の【アクセ】を付けることができる」(SINGLE, value = 장수, 0이면 제한 없음)
  EFFECT_ACCE_COST_DOWN = 904,    // 「このシグニにアクセするための…【起】能力の使用コストは《緑×1》減る」(SINGLE 표시, aux.AddAcce가 본다)
  EFFECT_NO_ATTACK_DAMAGE = 905,  // 「それはこのアタックで（あなたに）ダメージを与えない」(SINGLE, 어택하는 카드에. RESET_ATTACK)
  // 「…を支払わないかぎりアタックできない」「手札をＮ枚捨てないかぎり…アタックできない」: 어택 선언의 코스트(시그니에. ena_cost = 에나, value = 버릴 장수).
  // 낼 수 없으면 어택 후보가 아니고, 어택하면 그 시그니의 컨트롤러가 선언할 때 낸다. 여러 개면 모두
  EFFECT_ATTACK_COST = 906,
  EFFECT_SET_CLASS = 907,  // 「クラスを失い、＜…＞を得る」: 그 시점의 클래스를 value 하나로(타임스탬프 순으로 ADD_CLASS와 함께). value 0이면 클래스 없음
  EFFECT_ALL_CLASS = 908,  // 「このシグニはすべてのクラスを持つ」(SINGLE 표시. has_class가 늘 참)
  // 「（この）シグニがバニッシュされる場合、代わりに…」: 바니시될 카드에(SINGLE 또는 FIELD+대상). value(e, c) → 대신할 수 있는가(없으면 늘),
  // operation(e, tp, eg) = 대신하는 행동(eg = 그 카드). 「～てもよい」면 묻고, EFFECT_FLAG_REPLACE_FORCED면 반드시. 효과·배틀·룰 처리의 바니시 모두
  EFFECT_BANISH_REPLACE = 909,
  // 「…に置かれる場合、代わりに…に置かれる」: 옮겨질 카드의 컨트롤러에 거는 FIELD(SetTargetRange(자신, 상대)).
  // value(e, c, from_loc, to_loc, reason, rp) → 새 영역 LOCATION_*(그대로면 nil), 둘째 값이 true면 덱 맨 아래
  // 「…に置かれる / 場を離れる場合、代わりに…に置かれる」: SINGLE·FIELD(카드) 또는 플레이어에. value(e, c, from_loc, to_loc, reason, rp) → 새 위치(, 덱 맨 아래).
  //   예전 BANISH_TO_TRASH(812)·KILL_TO_TRASH(854)·ZERO_TO_TRASH(839)·LEAVE_TO_LTRASH(874)·LEAVE_EXCLUDE(828)·RESONA_TO_LTRASH(857)·CHECK_TO_TRASH(901)를 합쳤다(aux.REDIRECT)
  EFFECT_MOVE_REDIRECT = 910,
  // 「（追加で）《アタックフェイズアイコン》を持つ / 得る」: 카드(아츠·키·레조나의 출현 조건)에. value = TIMING_* 비트
  EFFECT_ADD_TIMING = 911,
  EFFECT_RIDE_TIMING = 912,  // 「【ライド】を《メインフェイズアイコン》と《アタックフェイズアイコン》を持つかのように使用できる」(플레이어에, WXK03-059)
  // 「ホログラフの効果によってあなたのデッキの一番上を公開する場合、代わりに…３枚見て…戻してから公開する」(플레이어에, WX16-004. aux.HolographTop이 본다)
  EFFECT_HOLOGRAPH_PEEK = 913,
  EFFECT_ATTACK_DOWN = 914,   // 「このシグニはダウン状態でもアタックできる」(SINGLE 표시, WX22-022)
  // 「…N度までしかアタックできない」: 카드에(SINGLE·FIELD) value(e, c) 또는 정수 = 이 턴에 그 카드가 어택할 수 있는 횟수(「一度しか」 = 1).
  //   플레이어에(SetTargetRange(0,1) 등) 걸면 시그니 어택 스텝마다 시그니 전체의 횟수, label 1이면 턴 전체. 예전 ATTACK_ONCE(814)·SIGNI_ATTACK_ONCE(863)를 합쳤다
  EFFECT_ATTACK_COUNT = 915,
  EFFECT_POWER_CAP = 916,  // 「このシグニのパワーはＮより大きくならない」: 다 계산한 뒤 value로 자른다(WX22-022 FAQ 3)
  // 「このターン、次にあなたが【出】能力を発動する場合、それの発動コストは…減る」(플레이어에, ena_cost = 줄일 기호). 다음 【出】을 발동하면 사라진다(WXK04-075 FAQ 2)
  EFFECT_ON_PLAY_COST_DOWN = 917,
  // 「正面に加えてその両隣のシグニゾーンにもアタックする」(SINGLE 표시, WXK04-070)
  EFFECT_ATTACK_BOTH_SIDES = 918,
  // 「効果によって得ている能力を失う」(SPK01-13 ⑤): SINGLE, snapshot = 그때 이 카드에 키워드를 주던 효과. 뒤에 얻는 것은 남는다(FAQ 5)
  EFFECT_LOSE_GAINED = 919,
  // 「…のシグニがシグニのない対戦相手のシグニゾーンにアタックする場合、代わりに…正面にあるかのように対戦相手にダメージを与える」
  // (플레이어에, target = 그 시그니. WX16-021). 정면이 아닌 빈 존·옆 존 어택도 데미지 한 번
  EFFECT_EMPTY_ZONE_DAMAGE = 920,
  // 「そのシグニが場を離れる場合、追加でこれによって付けたカードを公開し手札に戻す」(붙은 카드에 SINGLE, WX16-003 カンニング).
  // 붙은 시그니가 장을 떠나면 공개해 패에 넣고 EVENT_ATTACH_RETURNED
  EFFECT_ATTACH_RETURN = 921,
  // 「あなたがデッキからカードを探している間、このカードをデッキから公開し…を支払ってもよい。そうした場合、これを手札に加える」
  // (SINGLE, 덱에서. ena_cost = 낼 코스트. aux.Search가 본다, WXK06-029)
  EFFECT_SEARCH_REVEAL = 922,
  EFFECT_GROW_ANY_TYPE = 923,     // 「このルリグにグロウするためのルリグタイプは無視される」(SINGLE, 루리그 덱의 그 루리그. 이 루리그에서 다른 루리그로는 아니다, WX14-003 FAQ 1)
  // 「あなたは…の限定条件を無視して場に出すことができる」(플레이어에, target = 그 시그니). 장에 있는 동안도 맞지 않는 것으로 보지 않는다(WX14-003 FAQ 2)
  EFFECT_IGNORE_LIMIT_CARD = 924,
  // 「このゲームの間、あなたの＜レイラ＞が持つコイン技の《ゲーム１回》を《ゲーム２回》にし」(플레이어에, target = 그 루리그. SPK06-01)
  EFFECT_COIN_TECH_TWICE = 925,
  // 「あなたのライフクロスはリフレッシュによってトラッシュに移動しない」(플레이어에, WXDi-P00-041)
  EFFECT_NO_REFRESH_LIFE = 928,
  // 【ガード】의 추가·대체 코스트: FIELD를 플레이어에, value = 개수(겹치면 더한다), label = GUARD_COST_*. 예전 GUARD_ENA(929)·GUARD_EXTRA(831)·GUARD_TAX(931)·GUARD_BY_THREE(932)
  EFFECT_GUARD_COST = 929,
  EFFECT_ATTACK_DECLARE = 934,  // 「このシグニがアタックする場合、代わりに…してアタックし」(SINGLE, SetOperation): 어택을 선언할 때(「アタックしたとき」 트리거보다 먼저) 처리한다(WXDi-P05-069)
  EFFECT_COST_RECOLOR = 933,  // 「次に…使用する場合、その使用コストに含まれるエナコスト１つを選んで代わりに《無》として支払ってもよい」(플레이어에, SetTarget = 그 카드, EFFECT_FLAG_NEXT_USE면 한 번. WXDi-P06-066)
  EFFECT_COIN_USE_LIMIT = 938,
  EFFECT_NO_ATTACK_NEGATE = 940,  // 「あなたの効果によってシグニのアタックは無効にならない」(플레이어에. Duel.NegateAttack을 그 플레이어의 효과가 부르면 무시. WX24-P4-016 FAQ 2)
  EFFECT_ADD_NAME = 939,
  EFFECT_NO_BLOCK = 942,
  EFFECT_USE_FROM_TRASH = 943,
  EFFECT_REFRESH_LDECK = 945,  // 「次に…行うリフレッシュは「…ルリグデッキからカード１枚をルリグトラッシュに置く。」になる」(플레이어에, EFFECT_FLAG_NEXT_USE면 한 번. WX25-P2-009)
  EFFECT_TREAT_RESONA = 946,
  EFFECT_CRUSH_SWAP = 947,      // 「次に対戦相手のシグニによってあなたのライフクロス１枚がクラッシュされる場合、代わりに対戦相手のライフクロス１枚をクラッシュする」(플레이어에, SetTarget = 크러시하는 카드, 한 장마다 한 번. WX25-P3-004)
  EFFECT_CRUSH_TO_TRASH = 948,  // 「次にアタックによって…一番上のカードがクラッシュされる場合、チェックゾーンに置かれる代わりにトラッシュに置かれる」(라이프의 주인에, 라이프 버스트 없음. WX25-P3-032)
  EFFECT_NO_REFRESH = 949,      // 「あなたはリフレッシュできない」(플레이어에, 덱 0장으로 계속. WX25-P3-028)
  EFFECT_IGNITION_COST_DOWN = 951,  // 「次にあなたが使用するルリグの【起】能力の使用コストは《無》減る」(플레이어에, ena_cost = 뺄 기호, SetTarget이 없으면 루리그의 【起】. 「次に」면 쓰면 사라진다, WX25-CD1-17 FAQ 1)
  EFFECT_REDIRECT_ATTACK = 952, // 「対戦相手のシグニが正面にアタックする場合、代わりにこのシグニのあるシグニゾーンにアタックする」(시그니에 SINGLE. WXDi-CP02-TK01A)
  EFFECT_NO_SELF_DOWN_COST = 953, // 「そのルリグの【起】能力のコストで自身をダウンできない」(루리그에 SINGLE. WX26-P1-049)
  EFFECT_NO_DAMAGE_REPLACE = 954, // 「このシグニが対戦相手にダメージを与える場合、そのダメージは置き換えられない」(시그니에 SINGLE. WX26-P2-058)
  EFFECT_ASSIST_GROW_UNDER = 955, // 「アシストルリグのグロウコストを支払う際、《無×1》を支払う代わりにあなたのルリグの下からカード１枚をルリグトラッシュに置いてもよい」(플레이어에 FIELD. WX26-P2-049)
  EFFECT_TREAT_SIGNI = 956,       // 「あなたの効果１つによってこのカードを参照する場合、シグニとして扱ってもよい」(카드에 SINGLE. WX26-P2-084)
  EFFECT_ALL_NAMES = 950,       // 「場にあるこのルリグはすべてのルリグのカード名を得る」(SINGLE, 장에 있을 때. WX25-P3-037)   // 「あなたの効果１つによってこのシグニを参照する場合、レゾナとしても扱う」(SINGLE 표시. 스크립트가 aux.IsResona로 본다, WX25-P2-052)
  EFFECT_ASSIST_ATTACK = 944,  // 「このターン、あなたはレベル１以上のアシストルリグでアタックできる」(플레이어에, WX25-P1-048)  // 「このターン、あなたはそれら(트래시의 스펠)を使用してもよい」(스펠에 SINGLE, value = 쓸 수 있는 플레이어, WX25-P1-022)  // 「このシグニは、正面にアタックしている対戦相手のシグニとバトルしない」(SINGLE, WX25-P1-TK6)
  EFFECT_CRUSH_SUBSTITUTE = 941,  // 「ライフクロスが…によってクラッシュされる場合、代わりに…してもよい」(플레이어에, SetCost = 할 수 있나/대신 하는 것, SetTarget (e, 크러시하는 카드). 【ダブルクラッシュ】도 한 번에 대신. WX24-P4-009)  // 「このルリグはあなたのルリグトラッシュにある…と同じカード名としても扱う」(SINGLE, SetRange = 가진 쪽이 있어야 하는 곳, SetTarget (e,l) = 자기 루리그 트래시의 그 카드. WX24-P4-011)  // 「…《コインアイコン》をスペルとシグニにしか支払えない」(플레이어에, value = 낼 수 있는 카드 종류 TYPE_*)
  EFFECT_NO_COIN_GAIN = 935,  // 「あなたは《コインアイコン》を得られない」(플레이어에. WXDi-P07-006)
  EFFECT_PAY_AS_ENA = 937,      // 「…をエナゾーンにあるかのように…支払える」: 범위(SetTargetRange·SetTarget)의 카드를 에나처럼 낸다(트래시로).
                                //   value = 이 효과로 한 턴에 낼 수 있는 장수(0 = 제한 없음, 효과·그 카드 객체마다). 예: WXDi-P10-041(자기 아래 카드, 3장)
  EFFECT_ABILITY_VETO = 936,    // 「対戦相手のシグニの【自】【出】【起】能力が発動する場合、…てもよい。そうした場合、代わりに発動したその能力は何もしない」(장의 카드에 SINGLE, SetCost = 대신 하는 것. WXDi-P08-044). label 1: 「対戦相手のシグニの【自】能力が発動する場合、対戦相手が…を支払わないかぎり、その能力は何もしない」(루리그에도, SetEnaCost = 상대가 낼 것, SPDi43-01)
  EFFECT_MUST_TARGET = 930,  // 「対戦相手は、シグニの能力かシグニの効果で対象を選ぶ際、可能ならばこのシグニを対象とする」(WXDi-P03-053). 조건은 SetCondition
  // 「あなたが次に使用するコイン技の使用コストは《コイン×1》減る」(플레이어에, value = 줄이는 코인. 다음 コイン技를 쓰면 사라진다)
  EFFECT_COIN_TECH_COST_DOWN = 926,
  EFFECT_DAMAGE_SUBSTITUTE = 875,  // 「ダメージを受ける場合、代わりにこのキーを場からルリグトラッシュに置いてもよい」(플레이어에, handler = 그 카드)
  EFFECT_GROW_LEVEL_FREE = 872,    // 레벨 N(value)의 루리그에서 이 루리그로 그로우할 수 있다(SINGLE은 그 루리그에, FIELD는 플레이어에 target = 그 루리그)
  EFFECT_USE_AS_LDECK = 871,       // 「このターン、それをあなたのルリグデッキにあるかのように使用してもよい」(아츠에. value = 쓸 수 있는 플레이어, 색은 무시)
  EFFECT_ADD_LRIG_TYPE = 870,      // 「ルリグタイプを追加で得る」(루리그에. value = 루리그 타입 ID)
  EFFECT_CANNOT_LOSE = 862,     // 「このターン、あなたはゲームに敗北しない」(플레이어에)
  EFFECT_CANNOT_GROW = 858,     // 「あなたはグロウできない」(플레이어에. 효과로 그로우하는 것도. WX10-011 FAQ 1)
  // 「…対戦相手の効果によって＋(－)される場合、代わりに－(＋)される」: 플레이어에(상대 시그니) 또는 카드에. value = POWER_INVERT_*. 예전 INVERT_PLUS(853)·INVERT_MINUS(927)
  EFFECT_INVERT_POWER = 853,
  // 「ダメージを受けない」: FIELD를 플레이어에. SetTarget = 데미지를 주는 카드 필터, value(e, src, by, attack, p) → 막는가(aux.DAMAGE).
  //   EFFECT_FLAG_NEXT_USE = 「次にダメージを受ける場合、代わりに」(한 번). 예전 PREVENT_DAMAGE(804)·NO_LRIG_DAMAGE(866)를 합쳤다
  EFFECT_NO_DAMAGE = 850,
  EFFECT_ZONE_LOCK = 851,       // 「…それがあったシグニゾーンにシグニを新たに配置することができない」(플레이어에, value = 존 번호, 함수면 (e, 놓을 카드) → 존 번호 또는 -1)
  // 「…を支払う際、代わりに…を支払ってもよい」: 그 카드가 value의 색으로도 낸다(SINGLE·FIELD로 카드에, 에나 존·EFFECT_PAY_AS_ENA의 카드).
  //   예: 「《白》を支払う際、代わりにエナゾーンからこのシグニを」(SINGLE, value = 白), 「《赤》か《青》を支払う際、代わりに《白》を」(FIELD (LOCATION_ENA,0), SetTarget = 백, value = 赤|青).
  //   예전 PAY_SUBSTITUTE(897)를 합쳤다
  EFFECT_ADD_PAY_COLOR = 852,
  EFFECT_NEGATE_NEXT_ATTACK = 847,  // 「次にセンタールリグかシグニがアタックしたとき、そのアタックを無効にする」(플레이어에, 한 번)      // 「シグニを１体しか場に出すことができない」(FIELD를 플레이어에, value = 체수)
  EFFECT_DRAW_PHASE_COUNT = 838,  // 「ドローフェイズにカードを１枚しか引くことができない」(FIELD를 플레이어에, value = 장수)
  EFFECT_DOUBLE_MINUS = 840,     // 「…パワーが－される場合、代わりに２倍」: 플레이어에 걸면 그 플레이어의 시그니가 상대 시그니에 거는 마이너스, 카드에 걸면 그 카드에 걸리는 마이너스(코어가 등록할 때 2배). 플레이어에 건 것의 value 1 = 그 플레이어의 모든 효과(시그니가 아니어도)
  EFFECT_NO_REMOVE = 841,        // 「カードの効果を除き、自分で自分のシグニを場からトラッシュに置くことができない」(플레이어에)
  EFFECT_NO_NEGATE = 842,        // 「次にスペルを使用する場合…対戦相手の効果によって打ち消されない」(플레이어에, EFFECT_FLAG_NEXT_USE)
  // 「…ルリグのグロウコストは《無×0》になる」(FIELD를 플레이어에, target_ref = (e,c) 루리그 덱의 그 루리그)
  EFFECT_GROW_COST_ZERO = 835,
  // 「このシグニのパワーがN以上になったとき」를 보게 한다(SINGLE, value = N). 넘으면 EVENT_POWER_REACHED
  EFFECT_POWER_WATCH = 836,        // 「グロウフェイズをスキップする」(FIELD, SetTargetRange(1,0)=자기)
  EFFECT_GUARD_ICON = 815,       // 《ガードアイコン》を持つ(패). value -1 = 「【ガード】を失う」(예전 LOSE_GUARD 860)
  // 그로우 절차. SINGLE. cost_ref = 【グロウ】 조건(chk==0: 채울 수 있는가, 아니면 실행), declare_ref·min_cost_ref = 「グロウするためのコストは…減る」
  EFFECT_GROW_PROC = 816,
  EFFECT_GRANT_LIFEBURST = 818,   // 「あなたのすべての領域にある【ライフバースト】を持たないカードは【ライフバースト】…を得る」(FIELD, SetLabelObject = 라이프 버스트 원형. value 1이면 이미 가진 카드도 하나 더)
  // 「使用コストは…減る」(카드 밖에서). FIELD, SetTargetRange(1,0), target_ref = (e,c) 어느 카드, ena_cost = 빼는 기호, value = 몇 번
  EFFECT_REDUCE_COST = 821,
  // ライズ条件(용어집: ライズ. 코스트도 효과도 아니다). SINGLE. target_ref = (e,c) 밑이 될 자기 시그니. 그 시그니가 있는 존에 낸다.
  // value = 밑에 깔 시그니 수(0·1 = 1체), check_ref = 그 시그니들 (g) → bool(「レベルの異なる」 등). 2체 이상이면 나머지는 낼 때 고른다.
  // target_self = 나머지 소재의 위치(0 = 자기 시그니 존. 「トラッシュにある…３枚を重ね」면 LOCATION_TRASH, WXEX1-35)
  EFFECT_RISE = 823,
  EFFECT_ACCE = 824,              // 《アクセアイコン》를 가졌다(SINGLE 표시)
  // 「正面にアタックする場合、正面に加えてその隣のシグニゾーン１つにアタックしてもよい」(SINGLE)
  EFFECT_ATTACK_NEIGHBOR = 825,
  // 「あなたの能力か効果１つによって…レベルを参照する場合、１～４いずれかのレベル１つとして扱ってもよい」(FIELD, 덱·패·트래시의 카드에)
  // value = 다룰 수 있는 레벨 비트(1 << 레벨). 0이면 1~4. 「レベル４として」는 1 << 4, 「１～３」은 0b1110
  EFFECT_ANY_LEVEL = 826,
  // 「バニッシュされる場合、代わりにそのシグニに付いている【チャーム】１枚をトラッシュに置いてもよい」(FIELD·SINGLE)
  EFFECT_CHARM_GUARD = 827,
  // 「あなたのライフバーストが発動する場合、代わりに…二度発動する」(FIELD를 플레이어에)
  EFFECT_DOUBLE_BURST = 829,
  // 「あなたの他の…シグニ１体が対戦相手の効果によって場を離れる場合、代わりに…このシグニのパワーを－Nしてもよい」(FIELD, value = 파워)
  EFFECT_LEAVE_GUARD = 830,
  // 「…の効果によってバニッシュされない」. value_ref = (e,sc,sp): 그 효과의 카드·플레이어(EFFECT_IMMUNE과 같다). 룰·배틀로는 바니시된다
  EFFECT_BANISH_IMMUNE = 832,
  EFFECT_CANNOT_USE = 833,        // 「…を使用できない」(FIELD를 플레이어에, target_ref = (e,c) 어느 카드. 아츠·스펠)
  EFFECT_CANNOT_PLAY = 822,       // 「新たに場に出すことができない」(SINGLE, 놓으려는 시그니 자신)
  EFFECT_CANNOT_USE_ARTS = 820,   // 「アーツを使用できない」(FIELD, SetTargetRange(1,0)=자기)
  EFFECT_DISABLE_ABILITY = 819,   // 그 분류의 능력을 쓸 수 없다·발동하지 않는다. value = ABILITY_* 비트(「【出】能力は発動しない」)
};

// EFFECT_CROSS의 label: 이 시그니가 짝의 왼쪽/오른쪽에 있으면 크로스 상태
constexpr int64_t CROSS_LEFT = 0;   // 「《X》の左」
constexpr int64_t CROSS_RIGHT = 1;  // 「《X》の右」
// EFFECT_CANNOT_CRUSH의 value: 「ダメージ以外によってはクラッシュされない」(WD13-010)
constexpr int32_t CRUSH_NON_DAMAGE = 1;
// EFFECT_INVERT_POWER의 값
constexpr int32_t POWER_INVERT_PLUS = 1;   // ＋가 －로
constexpr int32_t POWER_INVERT_MINUS = 2;  // －가 ＋로
// EFFECT_GUARD_COST의 label
constexpr int64_t GUARD_COST_ENA = 0;       // 「追加で《無》を支払わないかぎり」(가드 한 번마다 《無》 value개, WXDi-P01-035)
constexpr int64_t GUARD_COST_ICON = 1;      // 「《ガードアイコン》を持つカードを追加でN枚捨てないかぎり」(WDK04-001)
constexpr int64_t GUARD_COST_TAX = 2;       // 「追加で手札を１枚捨てるか《無》を支払わないかぎり」(WXDi-P05-005)
constexpr int64_t GUARD_COST_BY_THREE = 3;  // 「《ガードアイコン》を持つカードを１枚捨てる代わりに手札を３枚捨ててもよい」(WXDi-P06-006, value 1)
constexpr int64_t GUARD_COST_ANY_HAND = 5;  // 「《ガードアイコン》を持つカードを１枚捨てる代わりに手札を１枚捨ててもよい」(WX24-P4-026): 패 아무 카드나 가드 1번
constexpr int64_t GUARD_COST_ENA_ALT = 4;   // 「《ガードアイコン》を持つカードを１枚捨てる代わりにエナゾーンから…１枚をトラッシュに置いてもよい」(WX24-P2-026, SetTarget = 그 에나 카드)
constexpr int64_t GUARD_COST_SIGNI_ALT = 6; // 「《ガードアイコン》を持つカードを１枚捨てる代わりにこのシグニを場からトラッシュに置いてもよい」(WX26-P1-073: 시그니에 SINGLE)
constexpr int64_t GUARD_COST_LOSE_ABILITY = 7; // 「《ガードアイコン》を持つカードを１枚捨てる代わりにこの能力を失ってもよい」(WX26-P1-002: 플레이어에 FIELD)
constexpr int64_t GUARD_COST_SCRIPT = 8;   // 「《ガードアイコン》を持つカードを１枚捨てる代わりに…してもよい」의 「…」를 SetCost로(chk 0이면 낼 수 있는가. WXDi-CP01-005: 플레이어에 FIELD)
// EFFECT_NO_MOVE의 정수 값(value 함수가 없을 때, 비트를 합칠 수 있다). 0이면 효과에 의한 이동 전부
constexpr int32_t NOMOVE_BANISH = 1;      // 「バニッシュされない」(효과·배틀·룰)
constexpr int32_t NOMOVE_BOUNCE = 2;      // 「場から手札に戻らない」
constexpr int32_t NOMOVE_SELF_TRASH = 4;  // 「自分でこのシグニを場からトラッシュに置くことができない」(자기 효과·코스트, 레조나 재료·리무브 포함)

// SetProperty. EFFECT_REDUCE_COST: 「次に…を使用する場合」 한 번 쓰면 사라진다
constexpr uint32_t EFFECT_FLAG_NEXT_USE = 0x1;
constexpr uint32_t EFFECT_FLAG_EICHI = 0x2;  // 【英知】 능력(「英知＝Ｎ」 조건이 붙은 능력. aux.EichiCon을 걸면 붙는다)
constexpr uint32_t EFFECT_FLAG_REPLACE_FORCED = 0x8;  // EFFECT_BANISH_REPLACE: 「～てもよい」가 아니다(반드시 대신한다)
// EFFECT_RESONA: 출현 조건의 레조나는 루리그 트래시에(「レゾナ１体をあなたの場からルリグトラッシュに置き」, WX08-005)
constexpr uint32_t EFFECT_FLAG_RESONA_LTRASH = 0x20;
// EFFECT_CANNOT_PLAY: 「（すでに場に出ている…はトラッシュに置かれる）」 장에 있는 것도 룰 처리로 트래시(WX14-017)
constexpr uint32_t EFFECT_FLAG_RULE_TRASH = 0x40;
// EFFECT_LOSE_KEYWORD: 그 카드 자신의 것은 늘 잃고, 다른 카드가 준 것은 이 효과보다 먼저 생긴 것만 잃는다(나온 순서, WXK03-002 FAQ 1, WX19-002 FAQ 13)
constexpr uint32_t EFFECT_FLAG_LOSE_TIMED = 0x80;
// EFFECT_CROSS: 「《A》の右　かつ　《B》の左」(WX13-031): 이 표시가 붙은 조건을 모두 채워야 이 카드의 조건이 성립한다
constexpr uint32_t EFFECT_FLAG_CROSS_ALL = 0x20000;
constexpr uint32_t EFFECT_FLAG_LAYER = 0x4;  // 《レイヤーアイコン》 능력(【レイヤー】로 주는 능력). 비트 8~15 = 그 카드 안의 레이어 번호(1부터, aux.LayerProp)
constexpr uint32_t layer_index(uint32_t property) { return (property >> 8) & 0xff; }
constexpr uint32_t EFFECT_FLAG_PAY_COLORED = 0x10000;  // 「この能力の使用コストは無色ではないカードでしか支払えない」(WX20-027)
// コイン技: 「オーネスト」「ベルセルク」처럼 코인을 내고 발동하는 이름 붙은 능력(WX16-002 FAQ 3. 코인만 내는 이름 없는 능력은 아니다)
constexpr uint32_t EFFECT_FLAG_COIN_TECH = 0x40000;
// EFFECT_LOSE_KEYWORD(+LOSE_TIMED): 「…を失い、新たに得られない」. 뒤에 나온 「得る」도 잃고, 「持つ」(EFFECT_FLAG_HAS)만 나온 순서로 정한다
constexpr uint32_t EFFECT_FLAG_NO_NEW = 0x80000;
// 키워드를 주는 효과가 「…を持つ」 문구다(「新たに得られない」로 막지 못한다, WX19-002 FAQ 13)
constexpr uint32_t EFFECT_FLAG_HAS = 0x100000;

// 능력의 분류(비트). 타입·코드에서 정하고(ability_type_of), 다르면 SetAbilityType으로 정한다.
// 능력이 아닌 것(생성된 지속 효과·크로스 조건 등)은 0
constexpr uint32_t ABILITY_AUTO = 0x1;        // 【自】
constexpr uint32_t ABILITY_ON_PLAY = 0x2;     // 【出】
constexpr uint32_t ABILITY_IGNITION = 0x4;    // 【起】
constexpr uint32_t ABILITY_CONTINUOUS = 0x8;  // 【常】
constexpr uint32_t ABILITY_LIFEBURST = 0x10;  // 【ライフバースト】
constexpr uint32_t ABILITY_TRAP = 0x40;       // 【トラップアイコン】
constexpr uint32_t ABILITY_USE = 0x20;        // 아츠·스펠·피스의 사용 효과

// 리셋. RESET_PHASE + PHASE_*: 그 페이즈 끝에 사라진다.
// 장을 떠나거나 뒷면이 되면 생성 효과는 객체와 함께 자동으로 끊기므로
// RESET_EVENT/RESETS_STANDARD는 유프로 스크립트 호환용으로만 받는다.
// RESET_PHASE | PHASE_END처럼 섞어 쓰므로 enum이 아니라 정수 상수로 둔다.
constexpr uint32_t RESET_PHASE = 0x40000000;
// 「次のあなたのターンまで」: 만든 플레이어의 다음 턴이 시작하기 직전에 사라진다(WDK10-009 FAQ)
constexpr uint32_t RESET_MY_TURN = 0x20000000;
constexpr uint32_t RESET_EVENT = 0x00001000;
// 「そのアタックの間」: 그 어택(배틀·대미지까지)이 끝나면 사라진다
constexpr uint32_t RESET_ATTACK = 0x10000000;
constexpr uint32_t RESETS_STANDARD = 0x01fe0000;

constexpr uint32_t PHASE_UP = 0x01;
constexpr uint32_t PHASE_DRAW = 0x02;
constexpr uint32_t PHASE_ENA = 0x04;
constexpr uint32_t PHASE_GROW = 0x08;
constexpr uint32_t PHASE_MAIN = 0x10;
constexpr uint32_t PHASE_ATTACK = 0x20;
constexpr uint32_t PHASE_END = 0x40;
// 어택 페이즈 안의 스텝(EFFECT_SKIP_PHASE 값에 쓴다)
constexpr uint32_t STEP_SIGNI_ATTACK = 0x100;
constexpr uint32_t STEP_LRIG_ATTACK = 0x200;

struct Effect {
  EffectId id = kNoEffect;
  uint32_t type = 0;
  uint32_t code = 0;
  uint32_t property = 0;
  uint32_t ability_type = 0;  // SetAbilityType으로 정한 분류. 0이면 ability_type_of가 정한다

  CardIdx owner_card = kNoCard;  // 만든 카드(e:GetOwner)
  CardIdx handler = kNoCard;     // 등록된 카드. kNoCard면 플레이어에 등록
  PlayerId owner_player = kNoPlayer;

  // 출처 분류. initial_effect 안에서 등록되면 인쇄(복사로 돌아도 인쇄).
  bool printed = false;
  bool granted = false;          // 능력 부여로 등록된 능력
  Cid text_cid = 0;              // 인쇄: 어느 텍스트의 능력인가
  EffectId copy_of = kNoEffect;  // 복사로 생긴 인쇄 효과면 그 복사 효과
  ObjId bind_oid = kNoObj;       // 생성: 등록 당시 객체. 객체가 바뀌면 끊긴다
  uint64_t timestamp = 0;        // 생성 효과의 등록 시각
  EffectId made_by = kNoEffect;  // 생성: 등록할 때 처리 중이던 능력(「…コイン技を無効にする」가 그 능력이 만든 효과를 묶는다)
  uint32_t made_turn = 0;        // 그때의 턴
  uint32_t made_desc = 0;        // 그 능력의 설명 번호. 자기 설명(desc)이 없을 때 로그·요청에 대신 쓴다
  uint64_t zone_tags = 0;        // 지정한 존에 건 효과면 그 존들(비트, wx_query_zone_effects, 3.46)

  uint32_t range = 0;  // 핸들러가 있어야 하는 LOCATION. 0 = 어디서나
  uint32_t target_self = 0, target_opp = 0;  // FIELD 대상 범위
  Cid flip_to = 0;  // EFFECT_RESONA: 이 출현 조건으로 내면 이 면(양면 레조나의 다른 면)으로 낸다

  int32_t value = 0;
  int value_ref = 0;      // Lua 함수(e,c) → 값
  int target_ref = 0;     // 지속 FIELD: (e,c) → bool 대상 필터. 트리거: (e,tp,eg,ep,ev,re,r,rp,chk)
  int condition_ref = 0;  // Lua 함수(e) → bool. 트리거는 (e,tp,eg,ep,ev,re,r,rp)
  int operation_ref = 0;  // Lua 함수(e,tp,eg,ep,ev,re,r,rp)
  int cost_ref = 0;       // 에나 외 코스트. 확정 뒤, 대상보다 먼저 돈다
  int declare_ref = 0;    // 사용 선언 때(코스트 전, 취소 가능) 모드 선택. (e,tp,eg,ep,ev,re,r,rp). 트리거는 대상 바로 앞에
  int check_ref = 0;      // EFFECT_RESONA: 고른 출현 조건 조합 (g) → bool
  int min_cost_ref = 0;
  int pay_limit_ref = 0;  // 「使用コストに含まれる《無》コストは…でしか支払えない」: (e, c) → 《無》를 낼 수 있는 색 비트(WX16-006)   // 아츠·스펠의 「使用コストは…減る」: (e,tp) → 가장 많이 줄였을 때의 에나 코스트(쓸 수 있는지 볼 때만)
  std::string ena_cost;   // 【起】의 에나 코스트. 아츠·스펠은 카드 데이터의 비용
  uint32_t timing = 0;    // 【起】의 사용 타이밍(TIMING_*). 0이면 메인 페이즈

  uint32_t reset = 0;
  uint32_t reset_count = 1;

  int64_t label = 0;
  uint32_t desc = 0;  // 효과 설명 번호(aux.Ability·aux.Stringid). 0 = 없음(설계: 효과 설명 문자열)

  // 《ターン1回》·《ゲーム1回》(용어집: ターン１回, ゲーム１回). 0 = 제한 없음
  uint32_t count_limit = 0;
  bool count_game = false;
  uint32_t count_used = 0;
  ObjId count_oid = kNoObj;  // 센 객체. 장을 떠났다 오면 새 객체라 다시 센다(턴 제한만)

  uint32_t coin_cost = 0;    // 코인 코스트(プライマル 등)
  uint32_t exceed = 0;       // エクシードＮ
  uint32_t encore = 0;       // アンコール 코인 수(아츠)
  std::string encore_cost;   // アンコール의 에나 코스트(アンコール －《黒》)
  int encore_ref = 0;        // アンコール의 그 밖의 코스트: function(e, tp, eg, ep, ev, re, r, rp, chk)(「アンコール －手札から…を１枚捨てる」)
  uint32_t bet = 0;          // ベット 코인 수(아츠. 용어집: ベット)
  uint32_t bet_max = 0;      // bet보다 크면 bet~bet_max 중에서 고른다(「ベット―好きな枚数」「《コイン》or《コイン》《コイン》」)
  bool has_bet_cost = false;  // ベット하면 사용 코스트가 bet_cost로 바뀐다(WDK08-Y06 「ベットする場合、使用コストは…になる」)
  std::string bet_cost;

  EffectId label_effect = kNoEffect;  // SetLabelObject(EFFECT_GRANT의 원형)
  EffectId grant_parent = kNoEffect;  // EFFECT_GRANT가 만든 복제면 그 부여 효과
  EffectId grant_src = kNoEffect;     // EFFECT_LTRASH_IGNITION의 복제면 원래 【起】

  // EFFECT_SUPPRESS: 억제하는 (효과, 객체). 객체 kNoObj = 객체 무관(생성 효과)
  std::vector<std::pair<EffectId, ObjId>> snapshot;

  bool registered = false;
  bool deleted = false;

  bool is_continuous() const { return (type & kActionTypes) == 0; }
  bool is_ability() const { return printed || granted; }
  bool is_trigger() const { return (type & (EFFECT_TYPE_TRIGGER_F | EFFECT_TYPE_TRIGGER_O)) != 0; }
};

class EffectTable {
 public:
  EffectId create();
  Effect* get(EffectId id) { return valid(id) ? &list_[id - 1] : nullptr; }
  const Effect* get(EffectId id) const { return valid(id) ? &list_[id - 1] : nullptr; }
  size_t size() const { return list_.size(); }
  // 이 코드의 효과가 등록된 적이 있는가(없으면 찾아볼 필요가 없다)
  bool seen(uint32_t code) const { return seen_.count(code) != 0; }
  void mark(uint32_t code) { seen_.insert(code); }

  template <class F>
  void for_each(F&& f) {
    for (auto& e : list_)
      if (e.registered && !e.deleted) f(e);
  }

 private:
  bool valid(EffectId id) const { return id != kNoEffect && id <= list_.size(); }
  std::unordered_set<uint32_t> seen_;
  std::deque<Effect> list_;  // 추가해도 참조가 안 깨진다
};

}  // namespace wx
