#pragma once
#include <functional>
#include <map>
#include <optional>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include "carddata.h"
#include "cost.h"
#include "effect.h"
#include "event.h"
#include "request.h"
#include "state.h"
#include "task.h"

struct lua_State;

namespace wx {

using CardDataFn = std::function<bool(Cid, CardData&)>;
// 스크립트 이름(예: "c123.lua")을 받아 내용을 돌려준다.
using ScriptFn = std::function<bool(const std::string& name, std::string& code)>;
using LogFn = std::function<void(const std::string&)>;

struct DuelConfig {
  uint64_t seed = 0;
  CardDataFn card_data;
  ScriptFn script;
  LogFn log;
  bool test_mode = false;               // 꺼져 있으면 테스트 모드 명령을 거부한다
  bool always_ask = false;              // 할 수 있는 게 없어도 묻기(기본: 있을 때만)
  PlayerId first_player = kNoPlayer;    // kNoPlayer면 코어 PRNG로 정한다
  bool reset_message = false;           // 만들 때 MSG_RESET부터 보낸다(되돌리기 재실행)
};

// 크러시된 라이프 클로스 한 장마다 크러시한 카드의 그때 정보(「このターンにあなたの青の＜ブルアカ＞のシグニがクラッシュした…１枚につき」 WX25-CP1-042)
struct CrushRecord {
  CardIdx src = kNoCard;
  PlayerId controller = kNoPlayer;
  uint32_t type = 0, color = 0;
  std::vector<uint32_t> classes;
  bool all_class = false;  // 「すべてのクラスを持つ」
};

struct PlayerState {
  // 센터 루리그가 타고 있는 시그니(乗る). 턴 종료 시까지. 장을 떠난 것은 남아 있어도 세지 않는다(용어집: ドライブ状態)
  std::vector<std::pair<CardIdx, ObjId>> rides;
  uint32_t refreshes_this_turn = 0;
  uint32_t coins = 0;  // 용어집: コイン. 시작 0장, 상한 5장
  bool coin_gained_game = false;  // 이 게임에 《コインアイコン》을 얻은 적이 있다(「このゲームの間に…得ていない場合」, WXDi-P07-006)
  uint32_t subscribers = 0;  // 용어집: 登録者数. 만 명 단위, 상한 없음
  std::map<uint32_t, int32_t> counters;  // 오리카용 플레이어 카운터(Duel.AddPlayerCounter). shortcut: 화면 표시·메시지 없음, 오리카가 쓰면 MSG를 붙인다
  uint32_t barriers[3] = {0, 0, 0};  // 【シグニバリア】·【ルリグバリア】 개수(WXDi-P12-001. 게임 끝까지, 능력이 아니다), 2 = 「コラボライバー」(ライバートークン, WXDi-CP01-005 FAQ 1)
  bool limit_upper = false;  // 【リミットアッパー】: 루리그 존에 1개까지, 게임 끝까지(WX24-P1-031 FAQ 1)
  std::vector<Cid> bonds;    // 絆を獲得したカード名(용어집: 絆. 공개, 게임 끝까지 잃지 않는다)
  uint32_t discarded_this_turn = 0;    // 이 턴에 버린 패(룰·코스트·출현 조건 포함. WD16-014 FAQ 1)
  std::vector<CardIdx> discarded_cards_this_turn;  // 이 턴에 버린 패 카드(「手札から＜ブルアカ＞のカードを捨てていた」 WXDi-CP02-055)
  uint32_t drawn_attack_this_turn = 0;  // 이 턴의 어택 페이즈에 뽑은 장수
  uint32_t drawn_nonphase_this_turn = 0;  // 이 턴에 드로 페이즈 이외에 뽑은 장수(WXK02-036)
  uint32_t drawn_this_turn = 0;           // 이 턴에 뽑은 장수(EFFECT_DRAW_LIMIT)
  uint32_t crushed_this_turn = 0;      // 이 턴에 크러시된 자기 라이프 클로스 수
  uint32_t checked_this_turn = 0;      // 그중 체크 존에 놓인 수(트래시로 간 것은 빼고)
  std::vector<CrushRecord> crush_log;  // 이 턴에 크러시된 자기 라이프 클로스마다(크러시한 카드가 있을 때만)
  uint32_t crushed_last_turn = 0;      // 직전 턴에 크러시된 자기 라이프 클로스 수(「直前のターンに…クラッシュされていた」)
  uint32_t extra_turns = 0;            // 「このターンの次に、追加の１ターンを得る」
  uint32_t skip_turns = 0;             // 건너뛸 다음 턴 수(「次のあなたのターンをスキップする」)
  uint32_t arts_used_this_turn = 0;    // 이 턴에 쓴 아츠 수(WD15-006)
  uint32_t spells_used_this_turn = 0;  // 이 턴에 쓴 스펠 수(WX09-018)
  uint32_t pieces_used_this_turn = 0;  // 이 턴에 쓴 피스 수(WXDi-P11-046)
  std::vector<CardIdx> used_this_turn;  // 이 턴에 쓴 아츠·스펠·피스(「このターンに…スペルを使用していた場合」 WXDi-P12-075)
  std::vector<CardIdx> used_this_game;  // 이 게임에 쓴 아츠·스펠·피스(「このゲームの間に…を使用している」 WXDi-CP02-001)
  uint32_t coins_paid_this_turn = 0;   // 이 턴에 낸 《コインアイコン》 수(WXDi-P09-039)
  uint32_t revived_this_turn = 0;      // 이 턴에 트래시에서 이 플레이어의 시그니 존에 나온 시그니 수(WXDi-P09-045)
  // 이 턴에 상대 효과로 옮겨진 것(PR-463): 1 장의 시그니가 떠남, 2 에나에서 트래시, 4 패에서 트래시
  uint8_t moved_by_opp_this_turn = 0;
  uint32_t grows_this_turn = 0;  // 이 턴에 이 플레이어의 루리그가 그로우한 횟수(센터·어시스트. WXDi-P03-002)
  uint32_t deck_trashed_this_turn = 0;  // 이 턴에 이 플레이어의 덱에서 트래시에 놓인 카드 수(이유 무관. WXDi-P03-065)
  std::vector<CardIdx> deck_trashed_cards_this_turn;  // 이 턴에 이 플레이어의 덱에서 트래시에 놓인 카드(WXDi-CP02-087)
  uint32_t ena_trashed_by_opp = 0;     // 이 턴에 상대 효과로 에나에서 트래시에 놓인 이 플레이어의 카드 수(WXDi-P02-038)
  uint32_t banished_this_turn = 0;     // 이 턴에 바니시된 이 플레이어의 시그니 수(WX13-026)
  uint32_t field_trashed_phase = 0;    // 이 페이즈에 장에서 트래시에 놓인 이 플레이어의 시그니 수(WX18-056)
  std::vector<CardIdx> left_field_phase;  // 이 페이즈에 장을 떠난 이 플레이어의 시그니(「そのアタックフェイズの間に…場を離れていた」 WX24-P2-075)
  uint32_t opp_to_deck_this_turn = 0;  // 이 턴에 이 플레이어의 효과로 상대 카드가 덱으로 옮겨진 장수(WDK09-014)
  uint32_t opp_effect_life_left_this_turn = 0;  // 이 턴에 상대 효과로 다른 영역으로 이동한 이 플레이어의 라이프 클로스 장수(대미지 크러시 제외, WX26-P1-048)
};

// 대전 종료(패배 확정). 코루틴을 타고 최상위까지 올라간다.
struct GameEnd {
  PlayerId winner;
};
// 효과나 리프레시에 의한 턴 종료(용어집: ターンを終了する)
struct TurnEnd {};
// 확정 전 선택을 취소함. 사용 절차 맨 앞까지 되감는다
struct Canceled {};

// 받아들여진 선택(MSG_CHOICE). 선택지 고르기면 descs에 고른 선택지의 설명 번호
struct Choice {
  PlayerId player = 0;
  uint8_t type = 0;
  uint32_t hint = 0;
  CardIdx source = kNoCard;
  uint32_t source_desc = 0;
  bool secret = false;
  std::vector<uint32_t> picks, descs;
};

// 지금 처리 중인 사용·발동 하나(대상 지정 기록)
struct ActCtx {
  EffectId effect = kNoEffect;
  PlayerId player = kNoPlayer;
  CardIdx card = kNoCard;
  std::vector<std::pair<CardIdx, ObjId>> targets;
  bool cancelable = false;
  bool negated = false;  // 효과가 打ち消され었다(스펠)
  bool no_negate = false;  // 상대의 효과로 打ち消されない(EFFECT_NO_NEGATE)
  std::vector<CardIdx> paid;  // 사용 코스트로 낸 에나(WX04-063)
  EffectId bounce = kNoEffect;  // 打ち消し한 효과가 「トラッシュから手札に戻す」면 그 효과
  PlayerId recast = 2;          // 「その後、あなたはそれをトラッシュから…コストを支払わずに限定条件を無視して使用してもよい」(WX07-014)의 플레이어
  std::vector<Choice> choices;  // 확정 전에 받아들인 선택(확정되면 MSG_CHOICE로 보낸다, 취소되면 버린다)
  bool bet = false;  // ベット했다(Duel.IsBet)
  uint32_t bet_coins = 0;  // ベット한 코인 수(Duel.GetBetCount)
  bool encore_fn = false;  // 함수로 낸 アンコール 코스트(확정 뒤에 낸다)
  CardIdx event_source = kNoCard;  // 트리거한 사건을 일으킨 시그니(Duel.GetBanisher·GetCrusher)
  CardIdx as_card = kNoCard;  // Duel.UseAs: 이 동안의 효과는 그 카드의 효과(「センタールリグは…【歌のカケラ】を使用する」 WX26-CP1-101)
  std::string base_cost;  // 카드 밖의 감소까지 뺀 사용 코스트(Duel.GetUseCost)
  std::optional<std::string> use_cost;  // 선언 때 정한 사용 코스트(Duel.SetUseCost)
  uint64_t zone_picks = 0;  // Duel.SelectZone으로 고른 존들(비트, 「シグニゾーン…を指定する」). 이 뒤에 등록하는 FIELD 효과에 존 꼬리표로 붙는다(3.46)
};

class Duel {
 public:
  explicit Duel(DuelConfig cfg);
  ~Duel();
  Duel(const Duel&) = delete;
  Duel& operator=(const Duel&) = delete;

  State state;
  EffectTable effects;
  PlayerState players[2];

  PlayerId turn_player = 0;
  uint32_t phase = 0;
  uint32_t step = 0;  // 어택 페이즈의 스텝(STEP_SIGNI_ATTACK·STEP_LRIG_ATTACK, 그 밖은 0)
  uint32_t turn_count = 0;
  PlayerId first_player = 0;

  const CardData& data(Cid cid);
  void log(const std::string& msg) const;
  uint32_t intern(const std::string& s);
  const std::string& str(uint32_t id) const { return strings_[id]; }

  // 카드를 만들고 initial_effect를 돌린다(대전 준비·테스트 모드).
  CardIdx new_card(Cid cid, PlayerId owner, ZoneId zone, Pos pos = Pos::Top, uint16_t print = 1);
  // 덱을 넣는다. 시작 전에만.
  // prints: 장마다 판본(짧거나 비면 1)
  void set_deck(PlayerId p, const std::vector<Cid>& main, const std::vector<Cid>& lrig,
                const std::vector<uint16_t>& main_prints = {}, const std::vector<uint16_t>& lrig_prints = {});

  // ── 진행(engine.cpp) ──
  enum class Result { Continue, NeedResponse, End };
  void start();  // 게임 시작 절차부터
  // 테스트 모드: 지금 장 상태 그대로 그 턴의 그 페이즈부터 시작한다.
  bool test_begin(PlayerId tp, uint32_t from_phase, bool first_turn = false);
  bool test_fire(EffectId id, PlayerId p);  // 조건과 상관없이 그 효과를 다음 처리 때 발동시킨다(스크립트 오류 찾기, 테스트 모드만)
  Result process();
  const Request* request() const { return pending_req_ ? &*pending_req_ : nullptr; }
  bool respond(Response r, Retry* why = nullptr);
  const std::vector<Action>& actions() const { return actions_; }
  bool ended() const { return ended_; }
  bool started() const { return started_; }
  PlayerId winner() const { return winner_; }
  // 항복·시간 초과·연결 끊김(WX_WIN_*): p가 지고 바로 끝난다. 이미 끝났으면 false
  bool surrender(PlayerId p, uint8_t reason);

  // ── 효과 등록 ──
  void register_effect(EffectId id, CardIdx handler);
  void grant_effect(EffectId id, CardIdx handler);
  void register_player_effect(EffectId id, PlayerId p);
  void delete_effect(EffectId id);

  // ── 효과 조작 ──
  EffectId become_copy(CardIdx c, Cid cid, PlayerId by, uint32_t reset);
  EffectId suppress_opponent_effects(PlayerId by, uint32_t reset);
  EffectId suppress_effect(EffectId target, PlayerId by, uint32_t reset);  // 「（ターン終了時まで、）この能力を失う」
  EffectId suppress_coin_techs(uint32_t turn, PlayerId by, uint32_t reset);  // 「…前のターンに発動したコイン技を無効にする」
  void note_maker(Effect& e);
  int32_t double_minus(CardIdx c);  // 「代わりに２倍－（マイナス）される」
  void note_down(CardIdx c);
  std::string modified_cost(PlayerId p, CardIdx c, std::string cost);  // 다른 효과의 코스트 수정을 적용
  uint32_t coin_tech_cost(PlayerId p, const Effect& e);  // 능력의 코인 코스트(「次に使用するコイン技の使用コストは…減る」 포함)
  void used_coin_tech(PlayerId p, const Effect& e);      // コイン技를 썼다: 「次に」 감소를 지운다  // 업 상태에서 다운 상태가 됐다: EVENT_BECAME_DOWN
  void reset_phase(uint32_t phase_bit);
  void reset_attack();  // RESET_ATTACK: 어택 하나가 끝났다

  // ── 카드 이동(이벤트를 일으킨다, trigger.cpp) ──
  // 옮겼으면 true. 「効果を受けない」 시그니는 효과로 시그니 존을 떠나지 않는다(false)
  bool move_card(CardIdx c, ZoneId to, uint32_t reason, PlayerId rp, Pos pos = Pos::Top,
                 EffectId re = kNoEffect);
  // 바니시했으면 true. 「バニッシュされない」면 아무것도 하지 않는다
  // by: 배틀로 바니시한 시그니. 효과면 re의 시그니(장에 있을 때)가 바니시한 시그니다. stay: 장을 떠나는 이동만 대체돼 장에 남음(WXDi-CP02-TK01A FAQ 5)
  bool banish(CardIdx c, uint32_t reason, PlayerId rp, EffectId re = kNoEffect, CardIdx by = kNoCard, bool shoot = false, bool stay = false);
  // 지금 트리거를 모으는 바니시를 한 시그니(Duel.GetBanisher). 룰·아츠·스펠·라이프 버스트면 kNoCard
  CardIdx banisher = kNoCard;
  CardIdx crusher = kNoCard;
  CardIdx battler = kNoCard;  // EVENT_BATTLE의 배틀 상대(Duel.GetBattleOpponent)  // 크러시한 시그니·루리그(Duel.GetCrusher)
  bool collecting = false;    // 트리거를 모으는 중(조건 함수)
  bool no_play_trigger = false;  // 지금 놓는 시그니의 【出】은 발동하지 않는다(Duel.PutOnField의 세 번째 값)
  // 血晶武装: from을 host 밑에 놓고 host를 血晶武装状態로(이미 그 상태면 이벤트 없음)
  void blood_arm(CardIdx host, CardIdx from, PlayerId rp);
  bool all_lrig_names(CardIdx c);  // EFFECT_ALL_NAMES: 장에서 모든 루리그 이름을 가진다
  bool same_name(CardIdx a, CardIdx b);  // 같은 이름(alias, 없으면 cid. 지금 텍스트 기준). EFFECT_ADD_NAME의 이름도
  std::vector<Cid> name_keys(CardIdx c);  // c가 가진 이름들(alias, 없으면 cid)
  uint32_t draw(PlayerId p, uint32_t n, uint32_t reason);
  // 존을 지운다. 안의 카드는 트래시로(WXK03-005 FAQ 1·5·6).
  void remove_zone(ZoneId z, PlayerId rp, EffectId re = kNoEffect);
  void raise(const Event& ev);

  // ── 값 계산(calc.cpp) ──
  Cid text_of(CardIdx c);
  uint8_t color_of(CardIdx c);
  std::vector<uint32_t> classes_of(CardIdx c);  // 클래스 코드(class_code)
  bool has_class(CardIdx c, uint32_t sys, uint32_t race);
  std::vector<uint32_t> lrig_types_of(CardIdx c);
  int32_t level_of(CardIdx c);
  int32_t limit_of(CardIdx c);
  int32_t base_value(CardIdx c, uint32_t code, int32_t printed);
  bool gain_blocked(CardIdx c, const Effect& e);
  // 파워 이벤트: 마지막으로 본 파워와 비교해 0 이하가 된 시그니에 EVENT_POWER_ZERO.
  // by가 있으면(파워 효과를 막 등록했다) 줄어든 시그니마다 EVENT_POWER_DOWN(rp = by)도
  void check_power(PlayerId by = kNoPlayer);
  std::unordered_map<ObjId, int32_t> last_power_;  // EFFECT_NO_GAIN_ABILITY로 e(얻는 능력)를 얻지 못하는가
  int32_t limit_cost_of(CardIdx c);  // 시그니가 리미트 합계에 더하는 값: 사용 리미트, 없으면 레벨
  uint32_t type_of(CardIdx c);
  std::vector<EffectId> abilities_of(CardIdx c);
  // 인쇄 능력 수와 그중 지금 가진 수(「能力を失う」 표시용, wx_query_card_state)
  std::pair<size_t, size_t> printed_abilities(CardIdx c);
  // 카드 정보 창용 지금 상태(wx_query_card_state): flags 1 인쇄 능력 일부 상실, 2 모두 상실, 4 모든 클래스
  struct CardStateView {
    uint32_t flags = 0;
    std::vector<uint32_t> classes, lrig_types;
  };
  CardStateView card_state(CardIdx c);
  int32_t power_raw(CardIdx c);
  int32_t power_of(CardIdx c);
  bool has_keyword(CardIdx c, uint32_t code);
  bool must_target_any(CardIdx c);  // 값 1인 EFFECT_MUST_TARGET(「能力か効果で…可能ならばこのシグニを対象とする」)
  Effect* move_blocked(CardIdx c, uint32_t to_loc, uint32_t reason, PlayerId rp);  // EFFECT_NO_MOVE로 이 이동이 막히는가
  bool has_no_move(CardIdx c, int32_t kind);  // 정수 값에 kind 비트가 있는 EFFECT_NO_MOVE가 걸려 있는가
  bool banish_blocked(CardIdx c, uint32_t reason, PlayerId rp);  // 바니시가 막히는가. 막은 것이 「次に」면 지운다
  // EFFECT_MOVE_REDIRECT 후보: 카드에 걸린 것(SINGLE·FIELD 대상) → 플레이어에 건 것 순서
  std::vector<Effect*> redirects_of(CardIdx c);
  // c가 to_loc로 놓일 때 적용할 수 있는 대체가 둘 이상이면 영향을 받는 쪽(컨트롤러)이 먼저 적용할 것을 고른다(WXDi-P13-045 FAQ 2).
  // killer: 그동안 Duel.GetBanisher()로 볼 카드
  Task<> choose_redirect(CardIdx c, uint32_t to_loc, uint32_t reason, PlayerId rp, CardIdx killer = kNoCard);
  std::unordered_map<CardIdx, EffectId> redirect_first_;  // choose_redirect로 고른 것. 다음 이동에서 쓰고 지운다
  // 「効果によって得ている能力を失う」: 다른 카드의 【常】·생성된 효과·조건이 붙은 인쇄 「…を得る」로 지금 가진 키워드를 이 턴 동안 잃는다(SPK01-13 FAQ 4)
  void lose_gained(CardIdx c);
  // 효과가 참조할 때 c를 다룰 수 있는 레벨 비트(실제 레벨 + EFFECT_ANY_LEVEL. 지금 처리하는 효과가 주인의 것일 때만, WD21-012)
  uint32_t any_levels(CardIdx c);  // EFFECT_LANCER 등

  bool effect_live(const Effect& e) const;
  // 그 존에 지금 걸린 효과: (만든 능력의 설명 번호, 그 카드 cid). 같은 능력이 만든 것은 하나로(wx_query_zone_effects, 3.46)
  std::vector<std::pair<uint32_t, Cid>> zone_effects(int32_t zone);
  bool effect_suppressed(const Effect& e);
  uint32_t location_of(CardIdx c) const;

  // ── 장 조회 ──
  CardIdx center_lrig(PlayerId p) const;
  CardIdx occupant(ZoneId z) const;  // 슬롯 존의 카드
  int32_t total_limit(PlayerId p);
  bool limit_cond_ok(CardIdx c, PlayerId p);
  bool can_play_signi(CardIdx c, ZoneId z);
  std::string zone_lock_cost(PlayerId p, ZoneId z);  // 그 존에 놓을 때 낼 에나(EFFECT_ZONE_LOCK + ena_cost)
  bool zone_locked(CardIdx c, ZoneId z, PlayerId p);  // EFFECT_ZONE_LOCK(코스트 없음)으로 c를 z에 새로 배치할 수 없다
  // 【ライズ】: c를 z의 시그니 위에 낼 수 있는가(ライズ条件). c에 라이즈가 있으면 그런 존에만 낸다
  bool has_rise(CardIdx c) { return c != ignore_rise_ && effects.seen(EFFECT_RISE) && has_keyword(c, EFFECT_RISE); }
  CardIdx ignore_rise_ = kNoCard;  // 「【ライズ】を無視して場に出す」(WXK08-003): 이 카드를 내는 동안 라이즈 조건이 없는 것처럼
  size_t key_max(PlayerId p);  // 장에 둘 수 있는 키 장수(보통 1, EFFECT_MULTI_KEY)
  bool rise_ok(CardIdx c, ZoneId z, PlayerId p) { return rise_effect(c, z, p) != nullptr; }
  // z에 낼 수 있게 하는 라이즈 효과(없으면 nullptr). accept면 나머지 소재 조합도 그것을 채워야 한다(리미트)
  Effect* rise_effect(CardIdx c, ZoneId z, PlayerId p, const std::function<bool(const std::vector<CardIdx>&)>* accept = nullptr);
  // c를 z에 냈을 때 장의 레벨 합계가 리미트 이하인가. 밑에 놓이는 시그니(z의 것과 extra)는 세지 않는다(WX15-043 FAQ)
  bool play_limit_ok(CardIdx c, ZoneId z, PlayerId p, const std::vector<CardIdx>& extra);
  // 2체 이상 라이즈: z의 시그니 말고 밑에 깔 수 있는 자기 시그니, 그 조합이 조건에 맞는가
  std::vector<CardIdx> rise_candidates(CardIdx c, ZoneId z, PlayerId p, const Effect& e);
  bool rise_mats_ok(ZoneId z, const Effect& e, const std::vector<CardIdx>& extra);
  // 낼 존을 정한 뒤 나머지 소재를 고른다(옮기기 전. 다음 move_card가 같이 밑에 깐다). 취소하면 거짓
  Task<bool> pick_rise(CardIdx c, ZoneId z, PlayerId p, bool cancelable);
  std::vector<CardIdx> rise_extra_;
  // Duel.PutOnField: zones 중 하나를 고르고(2체 이상 라이즈면 소재도) 효과로 낸다
  Task<bool> put_on_field(CardIdx c, PlayerId p, std::vector<ZoneId> zones, bool no_play, bool down, EffectId re);
  bool zone_ok(CardIdx c, ZoneId z, PlayerId p);  // 빈 존(라이즈면 조건에 맞는 시그니가 있는 존), 리미트, 정면 강제
  bool front_ok(PlayerId p, ZoneId z, CardIdx c = kNoCard);  // EFFECT_MUST_FRONT(c = 놓을 카드, 알면 그 카드를 막는 존 잠금도 본다)
  // 그 존(센터·어시스트)의 루리그 위에 next로 그로우할 수 있는가. 그로우 코스트를 낼 수 있는지까지
  bool can_grow(ZoneId z, CardIdx next);
  // 「レベル２のアシストルリグ１体はあなたのルリグデッキのレベル３のルリグ１枚にグロウする」(WX26-P1-049):
  // 어시스트 존의 루리그 위에 일반(어시스트 아님) 루리그로 그로우 가능 여부 및 실행
  bool can_grow_assist_to_main(PlayerId p, CardIdx assist, CardIdx next);
  Task<bool> grow_assist_to_main(PlayerId p, CardIdx assist, CardIdx next);
  // 루리그 3체가 모두 그 팀인가(용어집: チームアイコン). 루리그가 1체뿐이면 거짓
  bool team_ok(PlayerId p, const std::string& team);
  bool same_team(PlayerId p);  // 루리그 3체가 같은 팀을 함께 가졌는가(「ルリグ３体が同じチームの場合」)
  // 에나 지불에 쓰는 색. 【マルチエナ】면 모든 색(용어집: マルチエナ)
  uint8_t pay_color(CardIdx c);
  // 에나 지불. for_effect = 지금 코스트를 내는 효과(그 효과의 지불 제한을 본다)
  std::vector<PaySource> pay_sources(PlayerId p, EffectId for_effect = kNoEffect);
  bool paying_assist_grow_ = false;  // 어시스트 루리그 그로우 코스트 지불 중(EFFECT_ASSIST_GROW_UNDER)
  // EFFECT_PAY_AS_ENA: 이 턴에 그 효과(효과 번호 + 그 카드 객체)로 낸 장수. 턴이 바뀌면 비운다
  std::map<uint64_t, uint32_t> pay_as_ena_used_;
  uint64_t pay_as_ena_key(const Effect& e);
  uint32_t pay_as_ena_left(const Effect& e);  // 이 턴에 더 낼 수 있는 장수
  Effect* pay_as_ena_via(CardIdx c);          // c를 에나처럼 낼 수 있게 하는 효과(남은 장수가 있는 것), 없으면 nullptr
  bool can_pay(PlayerId p, const std::string& cost, EffectId for_effect = kNoEffect);
  ZoneId paid_to(CardIdx c);  // 지불한 카드가 가는 곳(키는 루리그 트래시)
  // 【エナチャージＮ】: 덱 위에서 N장을 에나로(용어집: エナチャージ). 옮긴 장수
  std::vector<CardIdx> ena_charge(PlayerId p, uint32_t n, uint32_t reason, PlayerId rp, EffectId re = kNoEffect);
  // 장에 있는 루리그 수(센터 + 어시스트)
  int lrig_count(PlayerId p) const;
  // 다음 선택 요청에 붙일 Lua 검증 함수(g) → bool. Duel.SetSelectCheck가 걸고 요청을 만들 때 가져간다
  int select_check_ref = 0;
  // 라이프 클로스를 위에서 n장 크러시(데미지 아님). 버스트는 룰 처리에서
  void crush(PlayerId p, uint32_t n, PlayerId by, bool damage = false, CardIdx src = kNoCard);
  bool cannot_crush(PlayerId p, bool damage);  // EFFECT_CANNOT_CRUSH
  // 플레이어에게 걸리는 FIELD 효과(SetTargetRange(1,0)=자기, (0,1)=상대)가 지금 적용되는가
  bool player_affected(PlayerId p, uint32_t code) { return player_effect(p, code) != nullptr; }
  // 플레이어에 건 FIELD 효과인가(SetTargetRange(1,0)·(0,1)·(1,1), 대상 필터 없음). 아니면 카드에 건 것
  static bool player_form(const Effect& e) { return (e.type & EFFECT_TYPE_FIELD) && !e.target_ref && e.target_self <= 1 && e.target_opp <= 1; }
  bool skipped(PlayerId p, uint32_t phase) {  // EFFECT_SKIP_PHASE: p의 그 페이즈·스텝을 건너뛰는가
    for (Effect* e : player_effects(p, EFFECT_SKIP_PHASE))
      if (static_cast<uint32_t>(e->value) & phase) return true;
    return false;
  }
  Effect* player_effect(PlayerId p, uint32_t code) {
    const auto list = player_effects(p, code);
    return list.empty() ? nullptr : list.front();
  }
  std::vector<Effect*> player_effects(PlayerId p, uint32_t code);
  // 【ライフバースト】を持つか(부여 포함. 용어집: バーストアイコン)
  bool has_burst(CardIdx c) {
    if (data(text_of(c)).life_burst) return true;
    for (Effect* g : player_effects(state.cards.get(c).owner, EFFECT_GRANT_LIFEBURST))
      if (!g->target_ref || call_filter(g->target_ref, g->id, c)) return true;  // SetTarget이 있으면 그 카드만(WXEX1-11)
    return false;
  }
  // 장의 시그니 c가 효과 src를 받지 않는가(EFFECT_IMMUNE)
  bool immune(CardIdx c, const Effect& src);
  PlayerId effect_player(const Effect& src) const;  // 그 효과를 쓰는 플레이어(처리 중이면 처리하는 플레이어)
  void crushed_to_ena(CardIdx c);      // 크러시된 카드를 에나로(CF_CRUSH_REFILL 대체 포함)
  const std::vector<CardIdx>& crushed_list() const { return crushed_; }
  // 효과로 시그니를 장에 낼 수 있는 존(빈 시그니 존, 레벨·리미트·한정 조건. 용어집: リミット)
  std::vector<ZoneId> signi_zones_for(CardIdx c, PlayerId p);
  // 그 플레이어가 카드를 본다(인지 기록 + 그 뷰에 공개)
  void confirm(PlayerId p, const std::vector<CardIdx>& cards);
  // 공개한다(「公開する」): 두 플레이어가 알게 되고 관전자에게도 보인다
  void reveal(const std::vector<CardIdx>& cards);
  // c를 host의 【アクセ】로 붙인다. 시그니 1체에 1장까지(용어집: アクセ). 붙일 수 없으면 false
  bool attach_acce(CardIdx c, CardIdx host);
  // 【チャーム】으로 붙인다. 「効果を受けない」 시그니에도 붙는다(용어집: チャーム)
  bool attach_charm(CardIdx c, CardIdx host);
  // 【ソウル】로 붙인다: 루리그 카드를 장의 시그니에(1체에 1장). 루리그의 아래 카드면 EVENT_UNDER_LEFT(용어집: ソウル)
  bool attach_soul(CardIdx c, CardIdx host);
  std::vector<Effect*> cost_recolors(PlayerId p, CardIdx c);  // EFFECT_COST_RECOLOR
  // c가 루리그(센터·어시스트)의 아래 카드면 그 루리그의 컨트롤러, 아니면 kNoPlayer
  PlayerId under_lrig_owner(CardIdx c) const;
  void raise_under_left(CardIdx c, PlayerId p);
  bool attack_negated = false;
  bool attack_hit_ = false;   // 어택 자체의 데미지를 주는 중(그 어택의 능력이 주는 데미지는 아니다)
  bool attack_damaged = false;  // 이 어택으로 상대에게 데미지를 줬다(「そのアタックによって対戦相手にダメージが与えられていない」, WXK11-018). 어택이 끝나면 지운다
  bool attack_all_guarded = false;  // 이 루리그 어택의 대미지를 모두 【ガード】했다(「そのアタックがすべて【ガード】されていた」, WXK11-006). 어택이 끝나면 지운다
  ZoneId attack_target_ = kNoZone;  // 정면 대신 어택한 존(치어 존·EFFECT_ATTACK_ZONE). Duel.GetAttackZone
  std::map<CardIdx, std::string> burst_tax_;  // 크러시된 카드 → 주인이 내야 발동하는 코스트. Duel.SetBurstCost(c, cost, 주인)
  std::map<CardIdx, std::pair<PlayerId, std::string>> burst_veto_;  // 크러시된 카드 → (막을 수 있는 플레이어, 코스트). Duel.SetBurstCost(c, cost, 상대)
  std::vector<CardIdx> no_burst_;  // 「この効果でクラッシュされたカードのライフバーストは発動しない」  // 지금 어택이 무효가 됐다(「そのアタックを無効にする」)
  bool put_key(PlayerId p, CardIdx key, uint32_t reason, EffectId re);  // 키를 키 존에. 있던 키는 루리그 트래시로
  // ドライブ状態(용어집). 센터 루리그는 타고 있는 시그니가 있으면, 시그니는 루리그가 타고 있으면
  bool is_drive(CardIdx c);
  void ride_on(PlayerId p, CardIdx c, bool add = false);  // add: 「すべての＜乗機＞のシグニに乗る」(WXK01-038)  // p의 센터 루리그가 c에 탄다. 다른 시그니에 타고 있었으면 갈아탄다
  // 【トラップ】(용어집: トラップ). 설치 / 표면으로 하고 《トラップアイコン》을 발동시킨다 / 그 능력(없으면 kNoEffect)
  void set_trap(CardIdx c, ZoneId z);
  void set_seed(CardIdx c, ZoneId z);
  void set_magicbox(CardIdx c, ZoneId z);  // 【マジックボックス】로 설치(있던 것은 앞면으로 트래시에, 용어집)
  bool set_layer(CardIdx c, ZoneId z, uint32_t layer);  // 3번 이후 뒷면 층에 놓는다(있던 것은 앞면으로 트래시)
  bool open_layer(CardIdx c);  // 3번 이후 뒷면 층의 카드를 그 자리에서 앞면으로
  bool open_magicbox(CardIdx c);           // 「表向きにしてシグニにする」: 그 존의 시그니로(장에 새로 나온 것이 아니다). 시그니가 아니거나 존에 시그니가 있으면 false
  bool trash_magicbox(CardIdx c, PlayerId rp);  // 「表向きにしトラッシュに置く」
  // 효과로 그로우한다(코스트 없이, 같은 레벨도 된다. 공통 루리그 타입은 필요). WX03-024
  // strict: 통상 그로우 조건(레벨이 하나 위)을 지킨다. 체크 존의 카드(뒤집은 피스)도 된다(WXDi-P16-001A FAQ 2)
  bool grow_by_effect(PlayerId p, CardIdx next, bool strict = false);
  bool grow_level_ok(PlayerId p, CardIdx base, CardIdx next);
  uint32_t center_grew_turn_[2] = {0, 0};  // 센터 루리그가 그로우한 턴(turn_count + 1. 0 = 아직). 「このターンにグロウしていない」
  bool grow_cost_zero(PlayerId p, CardIdx next);
  EffectId activate_effect(CardIdx c);
  bool next_attack_negated(bool signi);
  bool lancer_crush_ = false;  // EVENT_CRUSHED에 REASON_LANCER
  bool crushing_by_effect_ = false;  // 직접 효과 크러시 중(대미지·랜서 제외, WX26-P1-048)
  std::unordered_map<CardIdx, std::vector<Cid>> resona_mats_;  // 레조나가 출현 조건으로 트래시에 둔 카드(WX07-009)
  void note_arts_hit(CardIdx c, EffectId re);  // EVENT_ARTS_HIT
  std::vector<CardIdx> down_log_[2];  // 이 턴 메인 페이즈에 다운 상태가 된 카드(같은 카드가 여러 번이면 여러 번). WX05-042  // 카드의 사용 효과(EFFECT_TYPE_ACTIVATE)
  int32_t signi_limit(PlayerId p);       // EFFECT_SIGNI_LIMIT(없으면 3)  // EFFECT_GROW_COST_ZERO
  std::unordered_map<ObjId, bool> power_reached_;  // EFFECT_POWER_WATCH: 지난번에 값 이상이었나
  std::map<std::pair<ObjId, uint32_t>, uint32_t> keyword_gained_;  // EVENT_KEYWORD_GAINED: 지난번 (시그니, 키워드)의 얻은 수
  bool keyword_watch_on_ = false;  // 감시가 처음 켜질 때는 지금 상태만 기록한다(이미 가진 것은 「得た」가 아니다)
  bool bloom(CardIdx c);  // 【シード】를 개화한다(용어집: 開花する). 같은 존에 시그니가 있으면 false
  bool reface(CardIdx c);  // 장의 시그니를 뒷면으로 했다가 그 자리에서 앞면으로(새 객체). 장의 앞면 시그니가 아니면 false
  void open_trap(CardIdx c);
  size_t acce_cap(CardIdx host);
  // 어택 코스트(EFFECT_ATTACK_COST): 에나 기호를 이은 문자열과 버릴 장수
  std::pair<std::string, uint32_t> attack_cost(CardIdx c);
  bool attack_cost_ok(CardIdx c);  // 붙일 수 있는 【アクセ】 장수(보통 1. EFFECT_ACCE_LIMIT)
  bool fire_trap_icon(CardIdx c);  // 체크 존의 카드도(WX19-025). 그 뒤 체크 존에 남아 있으면 트래시로
  EffectId gain_trap(CardIdx c, CardIdx src);  // src의 인쇄된 트랩 능력을 c가 얻는다
  Task<bool> fire_trap_of(CardIdx c, CardIdx src);
  Task<bool> pay_by_effect(PlayerId p, std::string cost);
  // 「すべてのシグニ / 【トラップ】を好きなように配置し直す」: chooser가 카드 하나와 옮길 존을 고르기를 그만둘 때까지 되풀이한다(같은 객체)
  Task<bool> rearrange(PlayerId chooser, PlayerId p, bool trap);  // 효과 처리 중에 에나 코스트를 낸다(Duel.PayEna)  // 「それのトラップ能力を得て、その能力を発動する」(WX17-029): 바로 처리  // 장의 시그니의 《トラップアイコン》을 발동시킨다
  EffectId trap_ability(CardIdx c, bool printed_only = false);
  // 이 시그니들을 한꺼번에 낼 수 있는가(빈 존·레벨·리미트·한정 조건. 라이즈는 안 된다)
  bool can_put_all(const std::vector<CardIdx>& cards, PlayerId p);
  // 「…と場所を入れ替える」: 장의 x가 떠나고 y가 그 존에 새로 나올 수 있는가(레벨·리미트(x 제외)·라이즈 불가·배치 금지, WXDi-P14-058 FAQ 1)
  bool can_put_instead(CardIdx y, CardIdx x);
  bool use_forbidden(PlayerId p, CardIdx c);  // EFFECT_CANNOT_USE_ARTS·EFFECT_CANNOT_USE
  bool banish_immune(CardIdx c, const Effect& src);  // EFFECT_BANISH_IMMUNE
  bool immune_by(CardIdx c, const Effect& src, uint32_t code);
  bool effect_source(const Effect& src, CardIdx& from, bool& burst);
  bool shadowed(CardIdx c, PlayerId sel);  // 【シャドウ】·【シャドウ（…）】
  bool lancer_hits(CardIdx a, CardIdx d, uint32_t code);  // 【ランサー】·【ランサー（…）】가 배틀로 바니시하는 d에 듣는가
  // 바니시되는 대신 【チャーム】을 트래시에 놓을 수 있는가(EFFECT_CHARM_GUARD). 하면 charm_trash
  std::vector<EffectId> leave_guards(CardIdx c);
  Task<bool> ask_leave_guard(CardIdx d, bool battle);  // 배틀·룰 처리로 떠나는 것의 EFFECT_LEAVE_GUARD(label 2·3)
  std::vector<CardIdx> guarding_;  // 지금 떠남 대체를 처리하는 중인 카드(그 처리 안의 이동에는 다시 묻지 않는다)
  bool has_data(Cid cid);  // 카드 데이터가 있는가
  bool can_charm_guard(CardIdx c, uint32_t reason, EffectId re);
  void charm_trash(CardIdx c);
  // 「バニッシュされる場合、代わりに…」(【チャーム】·EFFECT_BANISH_REPLACE): 컨트롤러가 하나를 고르고 대신했으면 true
  Task<bool> replace_banish(CardIdx c, uint32_t reason, EffectId re = kNoEffect);
  // 지금 대신하는 중인 대체 효과. 하나의 바니시를 같은 능력으로 두 번 대신하지 않는다(WX12-024 FAQ 6)
  std::vector<EffectId> replacing_;
  // 「（あなたのルリグの）エクシードの値がＮ以下の能力１つをコストを支払わずに使用する」: lrig = kNoCard면 내 루리그 모두.
  // 《ターン１回》 같은 제한은 지킨다(WX21-Re04 FAQ 3), 늘어난 코스트는 낸다(FAQ 5)
  Task<bool> use_exceed_free(PlayerId p, CardIdx lrig, uint32_t max_exceed);
  // 코인(용어집: コイン). 상한 5장
  void gain_coin(PlayerId p, int32_t n);
  void gain_subscribers(PlayerId p, uint32_t n);
  void gain_barrier(PlayerId p, int kind, uint32_t n);  // 【シグニバリア】(0)·【ルリグバリア】(1)·ライバー(2)를 n개 얻는다
  void gain_bond(PlayerId p, Cid cid);                   // 그 카드명의 絆을 얻는다(이미 있으면 그대로)
  void lose_barrier(PlayerId p, int kind, uint32_t n);  // 「【シグニバリア】１つを失う」: 있는 만큼(WX24-P1-043)
  void gain_abilities(CardIdx c, Cid cid);
  // 「それの《レイヤーアイコン》能力１つを得る」: src의 레이어 효과(index가 0이 아니면 그 번호만)를 c가 얻는다
  void gain_layer(CardIdx c, CardIdx src, uint32_t index, uint32_t reset);
  void restore_zone(ZoneId z);  // 없앤 시그니 존을 되살린다
  // 「それの【自】能力１つを発動させる」(PR-366): 조건을 채운 것으로 그 트리거 능력을 대기열에
  bool fire_trigger(CardIdx c, uint32_t desc);
  PlayerId lose_request = kNoPlayer;  // 「あなたはゲームに敗北する」: 다음 룰 처리에서 진다  // 登録者数를 n만 명 얻는다
  bool pay_coin(PlayerId p, uint32_t n);
  // src(코인을 내는 카드)에 낼 수 있는 p의 코인. EFFECT_COIN_USE_LIMIT로 막힌 카드면 0
  uint32_t coins_for(PlayerId p, CardIdx src);
  // 【ゲート】를 놓는다. 이미 있으면 false
  bool place_gate(ZoneId z);
  // 【ウィルス】(용어집: ウィルス·感染状態). 이미 있거나 시그니 존이 아니면 놓지 않는다(false)
  bool place_hastur(ZoneId z);  // 【ハスターリク】을 놓는다(시그니 존, 이미 있어도 하나 더)
  bool place_virus(ZoneId z);
  bool remove_virus(ZoneId z, PlayerId by);
  // 서로 크로스 조건으로 이어진 시그니들(자신 포함). 크로스 상태가 아니면 빈 목록(용어집: クロスシグニ).
  // 짝이 능력을 잃어도 한쪽이 조건을 채우면 둘 다 크로스 상태다
  std::vector<CardIdx> cross_group(CardIdx c);
  bool is_cross(CardIdx c) { return !cross_group(c).empty(); }
  bool infected(CardIdx c);  // 【ウィルス】가 있는 시그니 존에 있다
  // 자기 루리그(센터·어시스트) 아래 카드(엑시드 코스트. 용어집: エクシード)
  std::vector<CardIdx> exceed_cards(PlayerId p);
  bool can_play_key(PlayerId p, CardIdx key);
  uint32_t timing_of(CardIdx c);  // 사용 타이밍(인쇄 + EFFECT_ADD_TIMING)
  bool no_up_by_effect(CardIdx c);  // 효과로 업하지 않는다(EFFECT_NO_UP 중 「アップフェイズに」만이 아닌 것)
  // 장에 있는 「…を得る」(EFFECT_GRANT) 부여를 대상마다 실제 능력으로 만든다(레이어 3)
  void sync_grants();
  bool grant_source_ok(const Effect& x);
  bool in_sync_ = false;
  // 덱 위에서 n번째에 놓는다. 덱이 n-1장보다 적으면 맨 아래(WDK09-011 FAQ 1)
  void move_to_deck_position(CardIdx c, uint32_t n, uint32_t reason, PlayerId rp, EffectId re);
  int32_t hand_limit(PlayerId p);
  // 이 턴에 어택했는가. 「アタックしているシグニとして」 나온 것은 아니다(WDK06-R09 FAQ 2)
  bool attacked_this_turn(CardIdx c) const { return attacked_.count(state.cards.get(c).oid) != 0; }
  bool can_attack(CardIdx c) {
    // ドライブ状態의 루리그는 어택할 수 없다. 시그니는 할 수 있다
    if ((location_of(c) & LOCATION_LRIG) && is_drive(c) && !has_keyword(c, EFFECT_DRIVE_ATTACK)) return false;
    if (has_keyword(c, EFFECT_CANNOT_ATTACK)) return false;
    if (effects.seen(EFFECT_ATTACK_COUNT)) {
      const auto it = attacked_.find(state.cards.get(c).oid);
      const uint32_t done = it == attacked_.end() ? 0 : it->second;
      for (Effect* e : affecting(c, EFFECT_ATTACK_COUNT))
        if (static_cast<int64_t>(done) >= eval_value(*e, c)) return false;
    }
    return true;
  }
  // 《ガードアイコン》: EFFECT_GUARD_ICON 값 0 = 얻는다, -1 = 「【ガード】を失う」(이쪽이 이긴다)
  bool has_guard(CardIdx c) {
    bool has = data(text_of(c)).guard;
    if (effects.seen(EFFECT_GUARD_ICON))
      for (Effect* e : affecting(c, EFFECT_GUARD_ICON)) {
        if (e->value < 0) return false;
        has = true;
      }
    return has;
  }
  // 효과 처리 하나가 끝날 때: 그 사이 덱으로 옮겨진 카드로 EVENT_MOVED_TO_DECK을 한 번 낸다
  void flush_deck_moves();
  // 《ターン1回》 등 횟수 제한
  bool count_ok(Effect& e);
  void count_use(Effect& e);
  // 그 타이밍에 쓸 수 있는 아츠·스펠·【起】(설계: 행동 열거)
  std::vector<Action> usable_actions(PlayerId p, uint32_t timing);
  // 위치 범위 안의 카드(존 순서). self/opp는 p 기준
  std::vector<CardIdx> cards_in(PlayerId p, uint32_t self_loc, uint32_t opp_loc);
  std::vector<ActCtx> chain;  // 처리 중인 사용·발동. back()이 지금 것
  CardIdx top_of(ZoneId z) const;

  lua_State* lua() const { return L_; }

  // ── 메시지(message.cpp) ──
  std::vector<uint8_t> take_messages(int view);  // 그 뷰에 쌓인 메시지를 꺼낸다
  size_t message_size(int view) const { return outbox_[view].size(); }
  uint32_t handle(CardIdx c) const;              // 메시지에서 카드를 가리키는 번호(객체 번호)
  void set_flags(CardIdx c, uint32_t flags);
  // 「アタックしているシグニとして場に出す」: 지금 어택 대신 배틀·데미지할 시그니(WDK-F03-15 FAQ 2)
  void add_extra_attacker(CardIdx c) { extra_attackers_.push_back({c, state.cards.get(c).oid}); }
  void msg_retry(PlayerId p, const Retry& why);

  // Lua 코루틴이 선택을 요청할 때 쓴다(script.cpp)
  std::optional<Request> lua_request;
  // Lua가 엔진 절차(예: 카드 사용)를 기다릴 때. 결과 bool을 Lua에 돌려준다
  std::function<Task<bool>()> lua_task;
  bool free_use_ = false;
  uint32_t cost_mult_ = 1;  // 「コストを２倍支払って使用する」(WXK06-005): 다음 사용의 왼쪽 위 코스트 배수
  Task<bool> use_card(Action a) { return use(a); }
  void request_end_turn() { end_turn_requested_ = true; }
  void request_end_main() { if (phase == PHASE_MAIN) end_main_requested_ = true; }
  bool enter_down_ = false;  // 「ダウン状態で場に出す」
  void fire_lifeburst(CardIdx c, PlayerId p = kNoPlayer);  // 「そのライフバーストを発動させる」(WX13-032). p 기본 = 주인
  uint32_t bounced_this_turn_ = 0;  // 이 턴에 장에서 패로 돌아간 시그니 수(양쪽. WXK02-040)
  uint32_t signi_attacks_this_turn_ = 0;  // 이 턴에 시그니 어택 스텝에서 한 어택(「シグニアタックステップにシグニで合計一度しか」 WX25-P2-TK02)
  uint32_t attacks_this_turn_ = 0;  // 이 턴의 어택 횟수(시그니·루리그. 「このターン四度目」 WXK06-024)
  bool extra_turn_now_ = false;  // 지금 턴이 효과로 추가된 턴인가(WX10-026)
  uint32_t extra_attack_phases_ = 0;  // 「追加のアタックフェイズを加える」(이 턴. WX22-010)
  bool extra_attack_now_ = false;     // 지금 어택 페이즈가 효과로 추가된 것인가
  bool end_attack_requested_ = false;  // 「このアタックフェイズを終了する」(WX10-026)
  // 효과로 「グロウする」(코스트를 낸다): 통상 그로우처럼 그로우할 수 있고 코스트를 낼 수 있을 때만
  Task<bool> grow_paying(PlayerId p, CardIdx next);
  Task<bool> damage_by_effect(PlayerId p, PlayerId by, CardIdx src) {
    co_await damage(p, 1, by, src);
    co_return true;
  }
  bool has_ability(CardIdx c) {
    sync_grants();
    bool any = false;
    effects.for_each([&](Effect& e) { any |= e.handler == c && e.is_ability() && ability_active(e); });
    return any;
  }  // 다음 use()는 코스트를 내지 않는다(「コストを支払わずに使用する」)
  std::function<int(lua_State*, const Response&)> lua_reply;
  // 효과 처리 기록(wx_set_trace): (처리 중인 효과의 설명 번호, 함수 이름, 카드, 효과 코드, 값). 비어 있으면 끔
  std::function<void(uint32_t, const char*, CardIdx, uint32_t, int32_t)> trace;
  void trace_card(const char* func, CardIdx c, uint32_t code = 0, int32_t value = 0) {
    if (trace && !chain.empty()) trace(desc_of(chain.back().effect), func, c, code, value);
  }

 private:
  // calc.cpp
  enum class Calc : uint8_t { Text, Color, Classes, Level, Limit, Abilities, Power, Disabled };
  struct Guard;
  bool cross_to(CardIdx c, CardIdx partner, int64_t side);  // c의 크로스 조건이 partner를 짝으로 채우는가
  bool computing(CardIdx c, Calc k) const;
  std::pair<Cid, EffectId> text_source(CardIdx c);
  // 효과의 설명 번호. 붙이지 않은 라이프 버스트는 그 카드의 LB 문장(cid × 32 + 31)
  uint32_t desc_of(EffectId id);
  uint32_t lb_desc(CardIdx c) { return text_of(c) * 32 + 31; }
  bool affects(Effect& e, CardIdx c);
  std::vector<Effect*> affecting(CardIdx c, uint32_t code);
  bool ability_active(Effect& e);
  bool has_ability(Effect& e);
  bool grant_holds(CardIdx c, Effect& e);
  std::vector<std::pair<uint64_t, EffectId>> ability_losses(CardIdx c);
  bool ability_disabled(const Effect& e);  // EFFECT_DISABLE_ABILITY
  uint64_t time_of(const Effect& e) const;
  int32_t eval_value(Effect& e, CardIdx c);
  std::unordered_set<uint64_t> computing_;

  // engine.cpp
  // co_await ask(req): 요청을 걸어 두고 멈춘다. 검증된 응답과 함께 다시 이어진다.
  struct Ask {
    Duel& d;
    Request req;
    bool await_ready() const noexcept { return false; }
    void await_suspend(std::coroutine_handle<> h) {
      if (req.source == kNoCard && !d.chain.empty()) {
        req.source = d.chain.back().card;
        if (!req.source_desc) req.source_desc = d.desc_of(d.chain.back().effect);
      }
      d.pending_req_ = std::move(req);
      d.resume_at_ = h;
      d.msg_request();
    }
    Response await_resume() {
      if (d.response_.cancel) throw Canceled{};
      return std::move(d.response_);
    }
  };
  Ask ask(Request r) { return Ask{*this, std::move(r)}; }
  Task<> game(bool setup, uint32_t from_phase);
  Task<> setup();
  Task<> turn(uint32_t from_phase);
  Task<> up_phase();
  Task<> draw_phase();
  Task<> ena_phase();
  Task<> grow_phase();
  Task<> main_phase();
  Task<> attack_phase();
  // 어택한 시그니의 배틀 또는 데미지. neighbor = 정면과 함께 어택하는 옆 존(EFFECT_ATTACK_NEIGHBOR)
  Task<> signi_battle(CardIdx a, PlayerId tp, ZoneId neighbor = kNoZone, ZoneId target = kNoZone);
  // 어택 데미지로 크러시하는 장수. 【ダブルクラッシュ】·【トリプルクラッシュ】는 겹치지 않고 큰 쪽
  uint32_t crush_count(CardIdx a) { return has_keyword(a, EFFECT_TRIPLE_CRUSH) ? 3 : has_keyword(a, EFFECT_DOUBLE_CRUSH) ? 2 : 1; }
  Task<ZoneId> attack_neighbor(CardIdx a, PlayerId tp);
  Task<ZoneId> attack_zone(CardIdx a, PlayerId tp);  // EFFECT_ATTACK_ZONE: 정면 대신 어택할 존
  Task<> lrig_attack_step(PlayerId tp, PlayerId opp);
  bool cannot_guard(PlayerId p, CardIdx c);
  bool guard_banned(PlayerId p);
  int32_t guard_cost(PlayerId p, int64_t kind);
  Task<bool> prevent_damage(PlayerId p, PlayerId by, CardIdx src);  // EFFECT_NO_DAMAGE·배리어로 막으면 true(「次に」면 그것을 쓴다)     // EFFECT_CANNOT_GUARD
  Task<> end_phase();
  Task<> forced_turn_end();
  void beat_to_trash();  // 【ビート】를 전부 트래시로(턴 끝)
  Task<> damage(PlayerId p, uint32_t n, PlayerId by, CardIdx src = kNoCard);
  Task<uint32_t> crush_substitute(PlayerId p, CardIdx src, uint32_t n);  // EFFECT_CRUSH_SUBSTITUTE를 묻고 n장 중 대신한 장수
  Task<std::vector<CardIdx>> pay_ena(PlayerId p, const std::string& cost, bool cancelable = false, EffectId for_effect = kNoEffect);
  // 아츠·스펠·【起】 사용(faq.txt 「スペルの使用手順」「アーツの使用手順」). 취소되면 false
  Task<bool> use(Action a);
  // faq.txt 「グロウの手順」. 에나 선택을 취소하면 false
  Effect* grow_proc(CardIdx next);  // EFFECT_GROW_PROC
  Task<bool> grow(PlayerId p, ZoneId z, CardIdx next, bool cancelable);
  // 용어집: キー. 코스트를 내고 키 존에. 이미 키가 있으면 그것을 루리그 트래시에
  Task<bool> play_key(PlayerId p, CardIdx key);
  // 레조나(용어집: レゾナ, 出現条件). 출현 조건 카드를 고르고(취소 가능) 체크 존 → 트래시 → 시그니 존
  Task<bool> play_resona(PlayerId p, CardIdx c, EffectId e);
  std::vector<CardIdx> resona_candidates(CardIdx c, Effect& e);
  bool resona_ok(CardIdx c, Effect& e, const std::vector<CardIdx>& mats, Retry* why = nullptr,
                 const std::vector<CardIdx>* cand = nullptr);
  bool resona_feasible(CardIdx c, Effect& e);
  std::vector<ZoneId> resona_zones(PlayerId p, const std::vector<CardIdx>& leaving);
  int32_t play_value_ = 0;   // 다음에 장에 나오는 카드의 EVENT_ON_PLAY ev(레조나: 출현 조건으로 트래시한 시그니의 레벨 합계)
  bool resona_raw_ = false;  // 레조나를 체크 존에 둘 때 「대신 루리그 덱」을 건너뛴다
  Task<std::vector<CardIdx>> pick_exceed(PlayerId p, uint32_t n, bool cancelable, int check = 0);
  bool exceed_ok(PlayerId p, const Effect& e);  // 엑시드 장수와 「エクシード１（白のカード）」 조건(check_ref)

  // 카드 밖의 「使用コストは…減る」(EFFECT_REDUCE_COST)와 그것을 뺀 사용 코스트
  std::vector<Effect*> cost_reducers(PlayerId p, CardIdx c);
  std::string use_cost(PlayerId p, CardIdx c, uint32_t mult = 1);
  // 「コストを支払わずに使用する」여도 내는 것: 다른 효과로 늘어난 사용 코스트(WXEX2-14 FAQ 4, WX19-002 FAQ 11)
  std::string added_use_cost(PlayerId p, CardIdx c);
  std::string added_ability_cost(PlayerId p, const Effect& e);  // 루리그 【起】에 늘어난 코스트(EFFECT_IGNITION_COST_UP)
  bool usable_as_ldeck(CardIdx c, PlayerId p);  // EFFECT_USE_AS_LDECK
  bool usable_from_trash(CardIdx c, PlayerId p);  // EFFECT_USE_FROM_TRASH
  std::string ability_cost(PlayerId p, const Effect& e);
  std::vector<Effect*> ignition_reducers(PlayerId p, const Effect& e);  // 그 【起】에 걸리는 EFFECT_IGNITION_COST_DOWN
  uint32_t coin_cost(const Action& a);
  // 프리어택·디펜스 스텝, 스펠 컷인처럼 쓸 게 있으면 묻는 창
  Task<> use_window(PlayerId p, uint32_t timing, uint32_t hint);
  bool can_use(const Action& a);
  bool can_bet(const Action& a);
  // 룰 처리 → 트리거를 더 할 게 없을 때까지(설계: 진행과 타이밍)
  Task<> resolve();
  Task<> resolve_trigger(Pending t);
  Task<bool> ability_vetoed(EffectId eid, CardIdx handler, PlayerId p);  // EFFECT_ABILITY_VETO
  Task<bool> rule_processing();  // rules.cpp. 하나라도 처리했으면 true

  // trigger.cpp
  std::vector<EffectId> active_single_triggers(CardIdx c);
  void collect(const Event& ev, const std::vector<EffectId>* pre_single);
  void push_pending(Effect& e, CardIdx handler, const Event& ev, PlayerId player = kNoPlayer);

  // message.cpp
  template <class F>
  void emit(uint16_t type, F&& body);
  template <class F>
  void emit_to(int view, uint16_t type, F&& body);
  void msg_reset();
  void msg_coin(PlayerId p);
  void msg_subscribers(PlayerId p);
  void msg_barrier(PlayerId p);
  void msg_bond(PlayerId p, Cid cid);
  void msg_marker(ZoneId z, uint8_t kind);
  void msg_zones();
  void msg_start();
  void msg_turn();
  void enter_phase(uint32_t p);
  void on_move(const MoveRecord& r);
  void on_shuffle(ZoneId z);
  void msg_reveal(CardIdx c, bool everyone = false);
  void msg_attack(CardIdx c);
  void msg_battle(CardIdx a, CardIdx d, int32_t ap, int32_t dp);
  void msg_player(uint16_t type, PlayerId p);
  void msg_win();  // MSG_WIN: winner_, win_reason_
  void msg_trigger(const Pending& t);
  void msg_request();
  void msg_choice(const Choice& c);
  void flush_choices();  // 처리 중인 사용·그로우가 확정됐다: 모아 둔 선택을 보낸다
  std::vector<uint8_t> outbox_[4];
  static constexpr size_t kMaxOutbox = 16u << 20;  // 꺼내 가지 않은 메시지 상한(바이트, 뷰마다)

  // script.cpp
  void init_lua();
  bool load_script(Cid cid);
 public:
  // Duel.LoadScript: script/<name>(오리카 상수 등 공용 파일)를 대전마다 한 번 읽는다. 없거나 오류면 거짓
  bool load_named_script(const std::string& name);
 private:
  void run_initial_effect(CardIdx c, Cid text, EffectId copy_of);
 public:
  // 「裏返す」: 양면 카드 c가 다른 면(cid)이 된다. 거짓이면 아무 일도 없었다
  bool flip(CardIdx c, Cid to, PlayerId by);
 private:
  bool call_filter(int ref, EffectId e, CardIdx c);
  bool call_condition(int ref, EffectId e);
  bool call_trigger_check(int ref, const Pending& t, bool is_target);
  int32_t call_value(int ref, EffectId e, CardIdx c);
  bool call_immune(int ref, EffectId e, CardIdx src, PlayerId p, bool burst = false);
  bool call_no_move(int ref, EffectId e, CardIdx c, uint32_t to_loc, uint32_t reason, PlayerId rp);
  bool call_damage_filter(int ref, EffectId e, CardIdx src, PlayerId by, bool attack, PlayerId p);
  // EFFECT_MOVE_REDIRECT의 value: 새 영역(0 = 그대로)과 덱 맨 아래인가
  std::pair<uint32_t, bool> call_redirect(int ref, EffectId e, CardIdx c, uint32_t from_loc, uint32_t to_loc, uint32_t reason, PlayerId rp);
  bool call_group_check(int ref, const std::vector<CardIdx>& g);
  std::string call_cost(int ref, EffectId e, PlayerId p, const std::string& base);
  // Lua 함수를 코루틴으로 돌린다. fn_ref == 0이면 __wx_resolve(대상 → 처리)
  Task<> run_lua(int fn_ref, const Pending& t, bool chk);
  void unref(int& ref);

  DuelConfig cfg_;
  lua_State* L_ = nullptr;
  std::unordered_map<Cid, CardData> data_;
  std::unordered_set<Cid> loaded_scripts_;
  std::unordered_set<std::string> loaded_named_;
  std::vector<std::string> strings_;
  std::unordered_map<std::string, uint32_t> string_ids_;

  CardIdx init_card_ = kNoCard;
  Cid init_text_ = 0;
  EffectId init_copy_ = kNoEffect;

  // 진행 상태
  Task<> root_;
  bool started_ = false, ended_ = false;
  PlayerId winner_ = kNoPlayer;
  uint8_t win_reason_ = 0;  // WX_WIN_*(0 룰)
  std::optional<Request> pending_req_;
  std::coroutine_handle<> resume_at_;
  Response response_;
  std::vector<Action> actions_;
  std::vector<Pending> pending_[2];
  std::vector<CardIdx> crushed_;  // 크러시되어 버스트 여부를 기다리는 카드
  // 「アタックしているシグニとして場に出す」로 나온 시그니(WDK-F03-15 FAQ 2). 어택한 시그니 대신 배틀·데미지
  std::vector<std::pair<CardIdx, ObjId>> extra_attackers_;
 public:
  CardIdx attacking = kNoCard;  // 지금 어택하고 있는 카드(「アタックしているシグニ」). 어택이 끝나면 kNoCard
 private:
  bool end_turn_requested_ = false;
  bool end_main_requested_ = false;
  std::unordered_map<ObjId, uint32_t> attacked_;  // 이 턴에 어택한 객체와 횟수
 public:
  // 이 턴에 그 플레이어의 에나 존에 놓인 (카드, 놓이기 전 위치)(「このターンにあなたのエナゾーンに…置かれていた」, 「デッキから…エナゾーンに移動していた」)
  std::vector<std::pair<CardIdx, uint32_t>> ena_log_[2];
  std::vector<std::pair<CardIdx, uint32_t>> ena_log_ce_[2];  // 그중 코스트·효과로 놓인 것(「このターンにコストか効果によって…置かれていた」 WX25-CD1-13)
 private:
  bool grew_this_turn_ = false, removed_this_turn_ = false;
  std::unordered_map<ObjId, int32_t> last_levels_;  // 룰 처리 2의 B 판정용
  std::vector<CardIdx> lrig_types_busy_;  // 루리그 타입을 계산하고 있는 카드(lrig_types_of 되부름)
  std::vector<CardIdx> deck_moved_;  // 지금 효과로 메인 덱에 옮겨진 카드
  std::vector<CardIdx> deck_trashed_;  // 지금 효과로 메인 덱에서 트래시에 옮겨진 카드(EVENT_DECK_TO_TRASH)
  std::vector<CardIdx> effect_trashed_;  // 지금 효과로 트래시에 옮겨진 카드(EVENT_EFFECT_TO_TRASH)
  EffectId effect_trashed_effect_ = kNoEffect;
  PlayerId effect_trashed_player_ = kNoPlayer;
  std::vector<CardIdx> effect_handed_;  // 지금 효과로 패에 간 카드(EVENT_EFFECT_TO_HAND)
  EffectId effect_handed_effect_ = kNoEffect;
  PlayerId effect_handed_player_ = kNoPlayer;
  std::vector<CardIdx> effect_ena_;  // 지금 효과로 에나에 간 카드(EVENT_EFFECT_TO_ENA)
  EffectId effect_ena_effect_ = kNoEffect;
  PlayerId effect_ena_player_ = kNoPlayer;
  std::vector<CardIdx> effect_played_;  // 지금 효과로 장에 나온 시그니(EVENT_EFFECT_PLAYED)
  EffectId effect_played_effect_ = kNoEffect;
  PlayerId effect_played_player_ = kNoPlayer;
  EffectId deck_moved_effect_ = kNoEffect;
  PlayerId deck_moved_player_ = kNoPlayer;
};

// 스크립트 상수(script/constant.lua의 엔진 블록)의 원본: 이름과 값. 러너가 파일을 다시 쓰고 맞는지 검사한다
std::vector<std::pair<const char*, long long>> script_constants();

}  // namespace wx
