// 진행 엔진. 게임 흐름을 룰 문서 순서대로 쓴다.
// 근거: 용어집(ターン, 各フェイズ, アタックフェイズ, バトル, ダメージ, リフレッシュ, ターンを終了する),
//       faq.txt 「ゲーム開始時」
#include <algorithm>
#include <cstring>

#include "cost.h"
#include "duel.h"
#include "wx_api.h"

namespace wx {

namespace {
std::vector<uint32_t> as_options(const std::vector<CardIdx>& v) { return {v.begin(), v.end()}; }

Request cards_req(PlayerId p, uint32_t hint, const std::vector<CardIdx>& cands, uint32_t min, uint32_t max) {
  Request r;
  r.type = ReqType::SelectCards;
  r.player = p;
  r.hint = hint;
  r.options = as_options(cands);
  r.min = min;
  r.max = max;
  return r;
}

Request yesno_req(PlayerId p, uint32_t hint) {
  Request r;
  r.type = ReqType::YesNo;
  r.player = p;
  r.hint = hint;
  r.options = {0, 1};
  return r;
}
}  // namespace

// ── 바깥 인터페이스 ──

void Duel::start() {
  if (started_) return;
  started_ = true;
  root_ = game(true, PHASE_UP);
}

bool Duel::test_begin(PlayerId tp, uint32_t from_phase, bool first_turn) {
  if (!cfg_.test_mode) {
    log("테스트 모드가 꺼져 있어 test_begin을 거부");
    return false;
  }
  if (started_) return false;
  started_ = true;
  turn_player = tp;
  first_player = first_turn ? tp : opponent(tp);
  turn_count = first_turn ? 0 : 1;
  root_ = game(false, from_phase);
  return true;
}

bool Duel::test_fire(EffectId id, PlayerId p) {
  const Effect* e = effects.get(id);
  if (!cfg_.test_mode || !e || e->handler == kNoCard) return false;
  Pending t;
  t.effect = id;
  t.handler = e->handler;
  t.player = p;
  t.event.cards = {e->handler};
  t.event.player = p;
  t.event.reason_player = p;
  t.event.reason_effect = id;
  pending_[p].push_back(std::move(t));
  return true;
}

Duel::Result Duel::process() {
  if (ended_ || !started_) return Result::End;
  if (pending_req_) return Result::NeedResponse;
  std::coroutine_handle<> h = resume_at_ ? std::exchange(resume_at_, {}) : root_.handle();
  if (!h || h.done()) {
    ended_ = true;
    return Result::End;
  }
  h.resume();
  if (root_.handle().done()) {
    ended_ = true;
    // 잡히지 않은 예외로 끝났으면 알린다(조용히 끝나지 않게)
    if (auto err = root_.handle().promise().error) {
      try {
        std::rethrow_exception(err);
      } catch (const std::exception& e) {
        log(std::string("진행 중 오류로 대전이 끝남: ") + e.what());
      } catch (...) {
        log("진행 중 알 수 없는 오류로 대전이 끝남");
      }
    }
    return Result::End;
  }
  return pending_req_ ? Result::NeedResponse : Result::Continue;
}

bool Duel::respond(Response r, Retry* why) {
  if (!pending_req_) return false;
  Retry reason;
  if (!validate(*pending_req_, r, reason)) {
    if (why) *why = reason;
    msg_retry(pending_req_->player, reason);
    return false;
  }
  // 선택 결과 알림(MSG_CHOICE): 행동 선택은 결과로 보이므로 뺀다. 확정 전 선택은 확정될 때 보낸다
  const Request& q = *pending_req_;
  if (q.type != ReqType::SelectAction && !r.cancel) {
    Choice c;
    c.player = q.player;
    c.type = static_cast<uint8_t>(q.type);
    c.hint = q.hint;
    c.source = q.source;
    c.source_desc = q.source_desc;
    c.secret = q.secret;
    c.picks = r.picks;
    for (uint32_t v : r.picks) {
      uint32_t d = 0;
      if (q.type == ReqType::SelectOption)
        for (size_t i = 0; i < q.options.size() && i < q.option_descs.size(); ++i)
          if (q.options[i] == v) d = q.option_descs[i];
      c.descs.push_back(d);
    }
    if (!chain.empty() && chain.back().cancelable) chain.back().choices.push_back(std::move(c));
    else if (!q.cancelable) msg_choice(c);  // 사용·그로우 밖의 취소할 수 있는 선택은 결과(이동 등)로 보인다
  }
  response_ = std::move(r);
  pending_req_.reset();
  return true;
}

// ── 게임 ──

Task<> Duel::game(bool do_setup, uint32_t from_phase) {
  try {
    if (do_setup) co_await setup();
    else msg_start();  // 준비 절차가 있으면 선공을 정한 그 자리에서 보낸다
    co_await turn(from_phase);
    for (;;) {
      while (players[turn_player].skip_turns) {
        --players[turn_player].skip_turns;
        turn_player = opponent(turn_player);
      }
      co_await turn(PHASE_UP);
    }
  } catch (const GameEnd& g) {
    winner_ = g.winner;
  }
  msg_win();
}

bool Duel::surrender(PlayerId p, uint8_t reason) {
  if (ended_ || !started_ || p > 1) return false;
  winner_ = opponent(p);
  win_reason_ = reason;
  pending_req_.reset();
  ended_ = true;  // 코루틴은 멈춘 그대로 둔다(대전을 지울 때 같이 사라진다)
  msg_win();
  return true;
}

// faq.txt 「ゲーム開始時」 1~5
Task<> Duel::setup() {
  CardIdx start_center[2] = {kNoCard, kNoCard};
  std::vector<CardIdx> start_assists[2];
  for (PlayerId p = 0; p < 2; ++p) {
    // 1. 레벨 0 루리그 1장 또는 3장(용어집: ルリグゾーン). 덱에는 3장 넘게 들어갈 수 있으므로 고른다
    const ZoneId ldeck = state.zones.find(p, ZoneKind::LrigDeck);
    std::vector<CardIdx> zero;
    for (CardIdx c : state.zones.get(ldeck).cards) {
      const CardData& d = data(state.cards.get(c).cid);
      if ((d.type & (TYPE_LRIG | TYPE_ASSIST_LRIG)) && d.level == 0) zero.push_back(c);
    }
    if (zero.empty()) continue;
    auto is_lrig = [this](CardIdx c) { return (data(state.cards.get(c).cid).type & TYPE_LRIG) != 0; };
    std::vector<CardIdx> chosen = zero;
    if (zero.size() > 1) {
      Request r = cards_req(p, HINT_START_LRIG, zero, 1, zero.size() >= 3 ? 3 : 1);
      r.check = [is_lrig](const std::vector<uint32_t>& picks, Retry& why) {
        if (picks.size() == 2) {
          why = {WX_RETRY_START_LRIG_COUNT};
          return false;
        }
        if (std::none_of(picks.begin(), picks.end(), is_lrig)) {
          why = {WX_RETRY_NO_CENTER};
          return false;
        }
        return true;
      };
      Response res = co_await ask(std::move(r));
      chosen.assign(res.picks.begin(), res.picks.end());
    }
    // 장에는 5(오픈)에서 놓는다. 그 전에는 뒷면이라 상대에게 보이지 않는다
    std::vector<CardIdx> centers;
    for (CardIdx c : chosen)
      if (is_lrig(c)) centers.push_back(c);
    if (centers.empty()) continue;
    start_center[p] = centers.front();
    if (chosen.size() == 3 && centers.size() > 1) {
      Response r = co_await ask(cards_req(p, HINT_CENTER_LRIG, centers, 1, 1));
      start_center[p] = r.picks[0];
    }
    if (chosen.size() == 3)
      for (CardIdx c : chosen)
        if (c != start_center[p]) start_assists[p].push_back(c);
  }

  // 2. 선공
  // じゃんけんに勝ったプレイヤーは先攻(용어집: ターン). 코어 PRNG로 정하고 바로 알린다(프레임은 코인토스로 보여 준다)
  first_player = cfg_.first_player != kNoPlayer ? cfg_.first_player : static_cast<PlayerId>(state.rng.below(2));
  turn_player = first_player;
  msg_start();
  // 대전 최소 조건: 시작 센터 루리그(레벨 0 루리그). 없으면 요청 없이 턴만 끝없이 돈다. 없는 쪽이 지고, 둘 다 없으면 승자 없음
  if (start_center[0] == kNoCard || start_center[1] == kNoCard) {
    for (PlayerId p = 0; p < 2; ++p)
      if (start_center[p] == kNoCard)
        log("대전 최소 조건을 충족하지 못해 끝남: P" + std::to_string(p + 1) + "에게 시작 센터 루리그(레벨 0 루리그)가 없다");
    throw GameEnd{start_center[0] != kNoCard ? PlayerId{0} : start_center[1] != kNoCard ? PlayerId{1} : kNoPlayer};
  }

  // 3. 셔플, 5장, 引き直し(선공부터 선언, 동시에 처리. 용어집: 引き直し)
  for (PlayerId p = 0; p < 2; ++p) {
    state.shuffle(state.zones.find(p, ZoneKind::MainDeck));
    draw(p, 5, REASON_RULE);
  }
  std::vector<CardIdx> back[2];
  for (PlayerId p : {first_player, opponent(first_player)}) {
    const auto hand = state.zones.get(state.zones.find(p, ZoneKind::Hand)).cards;
    Response r = co_await ask(cards_req(p, HINT_MULLIGAN, hand, 0, static_cast<uint32_t>(hand.size())));
    back[p].assign(r.picks.begin(), r.picks.end());
  }
  for (PlayerId p = 0; p < 2; ++p) {
    const ZoneId deck = state.zones.find(p, ZoneKind::MainDeck);
    for (CardIdx c : back[p]) state.move(c, deck);
    if (!back[p].empty()) {
      state.shuffle(deck);
      draw(p, static_cast<uint32_t>(back[p].size()), REASON_RULE);
    }
  }

  // 4. 라이프 클로스 7장
  for (PlayerId p = 0; p < 2; ++p) {
    const ZoneId deck = state.zones.find(p, ZoneKind::MainDeck);
    const ZoneId life = state.zones.find(p, ZoneKind::LifeCloth);
    for (int i = 0; i < 7; ++i)
      if (CardIdx c = top_of(deck); c != kNoCard) state.move(c, life);
  }

  // 5. 오픈
  for (PlayerId p = 0; p < 2; ++p) {
    if (start_center[p] == kNoCard) continue;
    state.move(start_center[p], state.zones.find(p, "lrig_center"));
    // 센터 루리그 오픈 때만 코인을 얻는다. 어시스트는 얻지 않는다(용어집: コイン)
    gain_coin(p, data(state.cards.get(start_center[p]).cid).coin);
    const char* assists[] = {"lrig_assist_left", "lrig_assist_right"};
    for (size_t i = 0; i < start_assists[p].size() && i < 2; ++i)
      state.move(start_assists[p][i], state.zones.find(p, assists[i]));
  }
  // 「ゲームを開始する際に、このルリグを表向きにしたとき」(WD22-013)
  for (PlayerId p : {first_player, opponent(first_player)}) {
    if (start_center[p] == kNoCard) continue;
    EffectId open = kNoEffect;
    effects.for_each([&](Effect& e) {
      if (e.handler == start_center[p] && e.code == EVENT_OPEN && e.operation_ref) open = e.id;
    });
    if (open == kNoEffect) continue;
    Pending t;
    t.effect = open;
    t.handler = start_center[p];
    t.player = p;
    co_await run_lua(effects.get(open)->operation_ref, t, false);
  }
  pending_[0].clear();
  pending_[1].clear();
  turn_count = 0;
}

Task<> Duel::turn(uint32_t from) {
  ++turn_count;
  effects.for_each([&](Effect& e) {
    if ((e.reset & RESET_MY_TURN) && e.owner_player == turn_player) delete_effect(e.id);
  });
  msg_turn();
  players[0].refreshes_this_turn = players[1].refreshes_this_turn = 0;
  grew_this_turn_ = removed_this_turn_ = false;
  attacked_.clear();
  ena_log_[0].clear();
  ena_log_[1].clear();
  ena_log_ce_[0].clear();
  ena_log_ce_[1].clear();
  attacks_this_turn_ = 0;
  signi_attacks_this_turn_ = 0;
  players[0].discarded_this_turn = players[1].discarded_this_turn = 0;
  players[0].discarded_cards_this_turn.clear();
  players[1].discarded_cards_this_turn.clear();
  players[0].drawn_attack_this_turn = players[1].drawn_attack_this_turn = 0;
  players[0].drawn_nonphase_this_turn = players[1].drawn_nonphase_this_turn = 0;
  players[0].drawn_this_turn = players[1].drawn_this_turn = 0;
  extra_attack_phases_ = 0;
  bounced_this_turn_ = 0;
  for (auto& pl : players) pl.crushed_last_turn = pl.crushed_this_turn;
  players[0].crushed_this_turn = players[1].crushed_this_turn = 0;
  players[0].checked_this_turn = players[1].checked_this_turn = 0;
  players[0].opp_effect_life_left_this_turn = players[1].opp_effect_life_left_this_turn = 0;
  players[0].crush_log.clear();
  players[1].crush_log.clear();
  players[0].arts_used_this_turn = players[1].arts_used_this_turn = 0;
  players[0].spells_used_this_turn = players[1].spells_used_this_turn = 0;
  players[0].pieces_used_this_turn = players[1].pieces_used_this_turn = 0;
  players[0].used_this_turn.clear();
  players[1].used_this_turn.clear();
  players[0].coins_paid_this_turn = players[1].coins_paid_this_turn = 0;
  players[0].revived_this_turn = players[1].revived_this_turn = 0;
  pay_as_ena_used_.clear();
  players[0].banished_this_turn = players[1].banished_this_turn = 0;
  players[0].moved_by_opp_this_turn = players[1].moved_by_opp_this_turn = 0;
  players[0].ena_trashed_by_opp = players[1].ena_trashed_by_opp = 0;
  players[0].deck_trashed_this_turn = players[1].deck_trashed_this_turn = 0;
  players[0].deck_trashed_cards_this_turn.clear();
  players[1].deck_trashed_cards_this_turn.clear();
  players[0].grows_this_turn = players[1].grows_this_turn = 0;
  players[0].opp_to_deck_this_turn = players[1].opp_to_deck_this_turn = 0;
  down_log_[0].clear();
  down_log_[1].clear();
  effects.for_each([](Effect& e) {
    if (!e.count_game) e.count_used = 0;
  });
  bool forced = false;
  try {
    if (from <= PHASE_UP) co_await up_phase();
    if (from <= PHASE_DRAW) co_await draw_phase();
    if (from <= PHASE_ENA) co_await ena_phase();
    if (from <= PHASE_GROW) co_await grow_phase();
    if (from <= PHASE_MAIN) co_await main_phase();
    if (from <= PHASE_ATTACK) {
      co_await attack_phase();
      // 「追加のアタックフェイズを加える」: 어택 페이즈 바로 뒤에
      while (extra_attack_phases_) {
        --extra_attack_phases_;
        extra_attack_now_ = true;
        co_await attack_phase();
        extra_attack_now_ = false;
      }
    }
    co_await end_phase();
  } catch (const TurnEnd&) {
    forced = true;
  }
  if (forced) co_await forced_turn_end();
  // 추가 턴(WX05-001): 같은 플레이어가 한 번 더
  if (players[turn_player].extra_turns) {
    --players[turn_player].extra_turns;
    extra_turn_now_ = true;
    co_return;
  }
  extra_turn_now_ = false;
  turn_player = opponent(turn_player);
}

// 용어집: アップフェイズ, 凍結
Task<> Duel::up_phase() {
  enter_phase(PHASE_UP);
  std::vector<CardIdx> mine;
  for (ZoneId z : state.zones.in_group(turn_player, ZG_FIELD))
    if (CardIdx c = occupant(z); c != kNoCard) mine.push_back(c);
  // 「…ないかぎり、…アップしない」(WXDi-P13-075 FAQ 1): SetOperation이 있는 EFFECT_NO_UP은 업하기 전에 그 처리를 한다.
  // 처리에서 피하면(e:SetLabel(1)) 그 효과를 지운다. 효과마다 따로 묻는다(FAQ 2)
  if (effects.seen(EFFECT_NO_UP))
    for (CardIdx c : mine) {
      if (!(state.cards.get(c).flags & CF_DOWN) || (state.cards.get(c).flags & CF_FROZEN)) continue;
      std::vector<EffectId> asks;
      for (Effect* e : affecting(c, EFFECT_NO_UP))
        if (e->operation_ref) asks.push_back(e->id);
      for (EffectId id : asks) {
        Effect* e = effects.get(id);
        if (!e || e->deleted) continue;
        Pending t;
        t.effect = id;
        t.handler = e->handler;
        t.player = e->owner_player;
        t.event.cards = {c};
        chain.push_back(ActCtx{t.effect, t.player, t.handler, {}, false});
        co_await run_lua(e->operation_ref, t, false);
        chain.pop_back();
        if (Effect* x = effects.get(id); x && x->label == 1) delete_effect(id);
      }
    }
  for (CardIdx c : mine)
    if (!(state.cards.get(c).flags & CF_FROZEN) && !has_keyword(c, EFFECT_NO_UP)) set_flags(c, state.cards.get(c).flags & ~CF_DOWN);
  for (CardIdx c : mine) set_flags(c, state.cards.get(c).flags & ~CF_FROZEN);
  // 「ターン開始時」: 업한 뒤에 발동한다(WX20-001 FAQ 1)
  Event start;
  start.code = EVENT_PHASE_START + PHASE_UP;
  start.player = turn_player;
  raise(start);
  co_await resolve();
}

// 용어집: ドローフェイズ, 先攻
Task<> Duel::draw_phase() {
  enter_phase(PHASE_DRAW);
  const bool first_turn = turn_player == first_player && turn_count == 1;
  const ZoneId deck = state.zones.find(turn_player, ZoneKind::MainDeck);
  int n = first_turn ? 1 : 2;
  for (Effect* e : player_effects(turn_player, EFFECT_DRAW_PHASE_COUNT)) n = std::min(n, static_cast<int>(e->value));
  // 「１枚引く場合、代わりに２枚」: 2장이면 4장(WXK01-002 FAQ 5)
  for (Effect* e : player_effects(turn_player, EFFECT_DRAW_PHASE_DOUBLE)) {
    (void)e;
    n *= 2;
  }
  for (int i = 0; i < n; ++i) {
    if (draw(turn_player, 1, REASON_RULE) == 0) break;
    if (state.zones.get(deck).cards.empty()) break;  // 리프레시하고 그대로 엔나 페이즈로
  }
  co_await resolve();
}

// 용어집: エナフェイズ. 패 1장 또는 장의 시그니 1체, 하지 않아도 된다
Task<> Duel::ena_phase() {
  if (skipped(turn_player, PHASE_ENA)) co_return;
  enter_phase(PHASE_ENA);
  // 「エナフェイズ開始時」(WX25-P2-005): 에나에 둘 카드를 고르기 전에 처리한다
  Event start;
  start.code = EVENT_PHASE_START + PHASE_ENA;
  start.player = turn_player;
  raise(start);
  if (!pending_[0].empty() || !pending_[1].empty()) co_await resolve();
  std::vector<CardIdx> cands = state.zones.get(state.zones.find(turn_player, ZoneKind::Hand)).cards;
  for (ZoneId z : state.zones.in_group(turn_player, ZG_FIELD)) {
    const ZoneKind k = state.zones.get(z).kind;
    if (k != ZoneKind::Signi && k != ZoneKind::Cheer) continue;
    if (CardIdx c = occupant(z); c != kNoCard) cands.push_back(c);
  }
  if (!cands.empty()) {
    Response r = co_await ask(cards_req(turn_player, HINT_ENA_CHARGE, cands, 0, 1));
    if (!r.picks.empty())
      move_card(r.picks[0], state.zones.find(turn_player, ZoneKind::Ena), REASON_RULE, turn_player);
  }
  co_await resolve();
}

// 용어집: グロウ, faq.txt 「グロウの手順」
// 센터 루리그만 그로우한다. 어시스트 루리그는 그 카드의 사용 타이밍에(faq.txt 「グロウフェイズ」)
Task<> Duel::grow_phase() {
  if (skipped(turn_player, PHASE_GROW)) co_return;
  enter_phase(PHASE_GROW);
  // 「グロウフェイズ開始時」(WX12-011, WXDi-P11-010A). 그로우하기 전에 처리한다
  Event start;
  start.code = EVENT_PHASE_START + PHASE_GROW;
  start.player = turn_player;
  raise(start);
  if (!pending_[0].empty() || !pending_[1].empty()) co_await resolve();
  const ZoneId cz = state.zones.find(turn_player, ZoneKind::LrigCenter);
  if (occupant(cz) != kNoCard && !grew_this_turn_) {
    std::vector<CardIdx> cands;
    for (CardIdx c : state.zones.get(state.zones.find(turn_player, ZoneKind::LrigDeck)).cards)
      if (can_grow(cz, c)) cands.push_back(c);
    if (!cands.empty()) {
      Response r = co_await ask(cards_req(turn_player, HINT_GROW, cands, 0, 1));
      if (!r.picks.empty()) {
        co_await grow(turn_player, cz, r.picks[0], false);
        grew_this_turn_ = true;
      }
    }
  }
  co_await resolve();
}

// 용어집: グロウ, アシストルリグ
bool Duel::can_grow(ZoneId z, CardIdx next) {
  const Zone& zone = state.zones.get(z);
  const CardIdx base = occupant(z);
  if (base == kNoCard || zone.absent) return false;
  const PlayerId p = zone.owner;
  if (state.cards.get(next).zone != state.zones.find(p, ZoneKind::LrigDeck)) return false;
  if (player_affected(p, EFFECT_CANNOT_GROW)) return false;
  const uint32_t t = type_of(next);
  if (zone.kind == ZoneKind::LrigCenter) {
    // 센터 루리그 위에 어시스트 루리그를 겹칠 수 없다
    if (!(t & TYPE_LRIG) || (t & TYPE_ASSIST_LRIG)) return false;
  } else if (zone.kind == ZoneKind::LrigAssist) {
    // 어시스트 루리그로만, 센터 루리그보다 높은 레벨로는 그로우할 수 없다
    const CardIdx center = center_lrig(p);
    if (!(t & TYPE_ASSIST_LRIG) || center == kNoCard || level_of(next) > level_of(center)) return false;
  } else {
    return false;
  }
  if (!grow_level_ok(p, base, next)) return false;
  // 「このルリグは…にしかグロウできない」(WX17-002)
  for (Effect* e : affecting(base, EFFECT_GROW_ONLY))
    if (e->target_ref && !call_filter(e->target_ref, e->id, next)) return false;
  const auto base_types = lrig_types_of(base);
  const auto types = lrig_types_of(next);
  const bool any_type = effects.seen(EFFECT_GROW_ANY_TYPE) && has_keyword(next, EFFECT_GROW_ANY_TYPE);
  if (!any_type && std::none_of(types.begin(), types.end(), [&](uint32_t x) {
        return std::find(base_types.begin(), base_types.end(), x) != base_types.end();
      }))
    return false;
  std::string cost = grow_cost_zero(p, next) ? std::string() : use_cost(p, next);
  if (Effect* g = grow_proc(next)) {
    Pending t;
    t.effect = g->id;
    t.handler = next;
    t.player = p;
    if (g->cost_ref && !call_trigger_check(g->cost_ref, t, true)) return false;
    if (g->min_cost_ref) cost = call_cost(g->min_cost_ref, g->id, p, cost);
  }
  const bool was_assist = paying_assist_grow_;
  paying_assist_grow_ = (zone.kind == ZoneKind::LrigAssist && (t & TYPE_ASSIST_LRIG) != 0);
  const bool ok = can_pay(p, cost);
  paying_assist_grow_ = was_assist;
  return ok;
}

bool Duel::grow_level_ok(PlayerId p, CardIdx base, CardIdx next) {
  if (level_of(next) == level_of(base) + 1) return true;
  // 「レベル０のルリグからこのルリグにグロウできる」(PR-469)·「レベルを無視してグロウできる」(PR-477)
  bool ok = false;
  for (Effect* e : affecting(next, EFFECT_GROW_LEVEL_FREE)) ok |= eval_value(*e, next) == level_of(base);
  for (Effect* e : player_effects(p, EFFECT_GROW_LEVEL_FREE))
    ok |= (!e->target_ref || call_filter(e->target_ref, e->id, next)) && eval_value(*e, next) == level_of(base);
  return ok;
}

bool Duel::grow_cost_zero(PlayerId p, CardIdx next) {
  for (Effect* e : player_effects(p, EFFECT_GROW_COST_ZERO))
    if (!e->target_ref || call_filter(e->target_ref, e->id, next)) return true;
  return false;
}

bool Duel::grow_by_effect(PlayerId p, CardIdx next, bool strict) {
  const ZoneId z = state.zones.find(p, ZoneKind::LrigCenter);
  const CardIdx base = occupant(z);
  const ZoneId from = state.cards.get(next).zone;
  const bool from_ok = from == state.zones.find(p, ZoneKind::LrigDeck) || (strict && from == state.zones.find(p, ZoneKind::Check));
  if (base == kNoCard || !from_ok) return false;
  if (!(type_of(next) & TYPE_LRIG) || (type_of(next) & TYPE_ASSIST_LRIG)) return false;
  if (strict && (player_affected(p, EFFECT_CANNOT_GROW) || !grow_level_ok(p, base, next))) return false;
  for (Effect* e : affecting(base, EFFECT_GROW_ONLY))
    if (e->target_ref && !call_filter(e->target_ref, e->id, next)) return false;
  const auto base_types = lrig_types_of(base);
  const auto types = lrig_types_of(next);
  const bool any_type = effects.seen(EFFECT_GROW_ANY_TYPE) && has_keyword(next, EFFECT_GROW_ANY_TYPE);
  if (!any_type && std::none_of(types.begin(), types.end(), [&](uint32_t x) {
        return std::find(base_types.begin(), base_types.end(), x) != base_types.end();
      }))
    return false;
  // 다운 상태에서 그로우하면 다운 상태로(WX03-024 FAQ 4)
  const uint32_t down = state.cards.get(base).flags & CF_DOWN;
  move_card(next, z, REASON_EFFECT, p);
  state.stack_on(base, next);
  if (down) set_flags(next, state.cards.get(next).flags | CF_DOWN);
  gain_coin(p, data(text_of(next)).coin);
  center_grew_turn_[p] = turn_count + 1;
  ++players[p].grows_this_turn;
  Event ev;
  ev.code = EVENT_GROW;
  ev.cards = {next};
  ev.player = p;
  ev.reason_player = p;
  raise(ev);
  return true;
}

// 「次にセンタールリグかシグニがアタックしたとき、そのアタックを無効にする」: 걸려 있으면 한 번 쓴다
void Duel::note_arts_hit(CardIdx c, EffectId re) {
  const Effect* e = effects.get(re);
  if (!e || !(location_of(c) & LOCATION_SZONE)) return;
  const CardIdx src = (e->type & kActionTypes) || e->printed ? e->handler : e->owner_card;
  if (src == kNoCard || !(data(text_of(src)).type & TYPE_ARTS) || state.cards.get(src).owner == state.cards.get(c).controller) return;
  Event ev;
  ev.code = EVENT_ARTS_HIT;
  ev.cards = {c};
  ev.player = state.cards.get(c).controller;
  ev.reason_effect = re;
  raise(ev);
}

void Duel::fire_lifeburst(CardIdx c, PlayerId p) {
  const Card& card = state.cards.get(c);
  // 「あなたは…ライフバーストを…発動させてもよい」: 발동하는 플레이어가 처리한다(WXEX2-40 FAQ 2)
  if (p > 1) p = card.owner;
  Pending t;
  t.handler = c;
  t.player = p;
  t.burst_card = c;
  t.event.code = EVENT_CRUSHED;
  t.event.cards = {c};
  t.event.player = card.owner;
  std::vector<EffectId> list;  // 원래 라이프 버스트와, 발동하는 플레이어의 효과로 얻은 라이프 버스트(WXEX1-11 FAQ 8: 둘 다)
  effects.for_each([&](Effect& e) {
    if (e.handler == c && (e.type & EFFECT_TYPE_LIFEBURST) && list.empty()) list.push_back(e.id);
  });
  const bool printed = !list.empty();
  for (Effect* g : player_effects(p, EFFECT_GRANT_LIFEBURST))
    if (g->label_effect != kNoEffect && (!printed || g->value == 1) && (!g->target_ref || call_filter(g->target_ref, g->id, c))) {
      // 얻은 라이프 버스트: 원형을 그 카드의 능력으로 복제한다(룰 처리의 크러시와 같다)
      const Effect tmpl = *effects.get(g->label_effect);
      const EffectId id = effects.create();
      Effect& n = *effects.get(id);
      n = tmpl;
      n.id = id;
      n.handler = c;
      n.owner_player = card.owner;
      list.push_back(id);
    }
  for (EffectId id : list) {
    t.effect = id;
    pending_[p].push_back(t);
    Event lb;
    lb.code = EVENT_LIFEBURST;
    lb.cards = {c};
    lb.player = card.owner;
    raise(lb);
  }
}

// label 1 = 「次にシグニがアタックしたとき」: 시그니 어택만(루리그 어택에는 남는다, WXDi-P02-079)
bool Duel::next_attack_negated(bool signi) {
  for (PlayerId p = 0; p < 2; ++p)
    for (Effect* e : player_effects(p, EFFECT_NEGATE_NEXT_ATTACK)) {
      if (e->label == 1 && !signi) continue;
      delete_effect(e->id);
      return true;
    }
  return false;
}

EffectId Duel::activate_effect(CardIdx c) {
  EffectId id = kNoEffect;
  const Cid text = text_of(c);
  effects.for_each([&](Effect& e) {
    if (!id && e.handler == c && (e.type & EFFECT_TYPE_ACTIVATE) && e.printed && e.text_cid == text) id = e.id;
  });
  return id;
}

Effect* Duel::grow_proc(CardIdx next) {
  Effect* out = nullptr;
  const Cid text = text_of(next);
  effects.for_each([&](Effect& e) {
    if (e.code == EFFECT_GROW_PROC && e.handler == next && e.printed && e.text_cid == text) out = &e;
  });
  return out;
}

// faq.txt 「グロウの手順」: 공개·선언 → 그로우 코스트 → 겹치기 → (룰 처리) → 【出】
Task<bool> Duel::grow_paying(PlayerId p, CardIdx next) {
  const ZoneId z = state.zones.find(p, ZoneKind::LrigCenter);
  if (!can_grow(z, next)) co_return false;  // 낼 수 없는 코스트를 묻지 않는다(PR-476 AI 덱 랜덤 대전에서 발견)
  co_return co_await grow(p, z, next, false);
}

bool Duel::can_grow_assist_to_main(PlayerId p, CardIdx assist, CardIdx next) {
  const ZoneId z = state.cards.get(assist).zone;
  if (z == kNoZone || state.zones.get(z).kind != ZoneKind::LrigAssist || state.zones.get(z).owner != p || occupant(z) != assist) return false;
  if (state.cards.get(next).zone != state.zones.find(p, ZoneKind::LrigDeck)) return false;
  if (player_affected(p, EFFECT_CANNOT_GROW)) return false;
  const uint32_t t = data(text_of(next)).type;
  if (!(t & TYPE_LRIG) || (t & TYPE_ASSIST_LRIG)) return false;
  if (!grow_level_ok(p, assist, next)) return false;
  for (Effect* e : affecting(assist, EFFECT_GROW_ONLY))
    if (e->target_ref && !call_filter(e->target_ref, e->id, next)) return false;
  const auto base_types = lrig_types_of(assist);
  const auto types = lrig_types_of(next);
  const bool any_type = effects.seen(EFFECT_GROW_ANY_TYPE) && has_keyword(next, EFFECT_GROW_ANY_TYPE);
  if (!any_type && std::none_of(types.begin(), types.end(), [&](uint32_t x) {
        return std::find(base_types.begin(), base_types.end(), x) != base_types.end();
      }))
    return false;
  std::string cost = grow_cost_zero(p, next) ? std::string() : use_cost(p, next);
  if (Effect* g = grow_proc(next)) {
    Pending pt;
    pt.effect = g->id;
    pt.handler = next;
    pt.player = p;
    if (g->cost_ref && !call_trigger_check(g->cost_ref, pt, true)) return false;
    if (g->min_cost_ref) cost = call_cost(g->min_cost_ref, g->id, p, cost);
  }
  return can_pay(p, cost);
}

Task<bool> Duel::grow_assist_to_main(PlayerId p, CardIdx assist, CardIdx next) {
  if (!can_grow_assist_to_main(p, assist, next)) co_return false;
  const ZoneId z = state.cards.get(assist).zone;
  co_return co_await grow(p, z, next, false);
}

Task<bool> Duel::grow(PlayerId p, ZoneId z, CardIdx next, bool cancelable) {
  std::vector<CardIdx> paid;
  bool canceled = false;
  Effect* proc = grow_proc(next);
  Pending t;
  if (proc) {
    t.effect = proc->id;
    t.handler = next;
    t.player = p;
    chain.push_back(ActCtx{proc->id, p, next, {}, cancelable});
  }
  const bool was_assist = paying_assist_grow_;
  paying_assist_grow_ = (state.zones.get(z).kind == ZoneKind::LrigAssist && (type_of(next) & TYPE_ASSIST_LRIG) != 0);
  try {
    // 「このカードの上にグロウするためのコストは…減る」(WX10-010): EFFECT_REDUCE_COST가 그로우에도 걸린다
    std::string cost = grow_cost_zero(p, next) ? std::string() : use_cost(p, next);
    if (proc) chain.back().base_cost = cost;
    if (proc && proc->declare_ref) co_await run_lua(proc->declare_ref, t, false);
    if (proc && chain.back().use_cost) cost = *chain.back().use_cost;
    paid = co_await pay_ena(p, cost, cancelable);
  } catch (const Canceled&) {
    canceled = true;
  }
  paying_assist_grow_ = was_assist;
  if (canceled) {
    if (proc) chain.pop_back();
    co_return false;
  }
  // 「次にルリグをグロウする場合…減る」: 줄일 것이 없었어도 그 그로우에 쓴 것이다(WXDi-P09-001 FAQ 2)
  for (Effect* r : cost_reducers(p, next))
    if (r->property & EFFECT_FLAG_NEXT_USE) delete_effect(r->id);
  for (CardIdx e : paid) move_card(e, paid_to(e), REASON_COST, p);
  if (proc) {
    chain.back().cancelable = false;
    flush_choices();
    if (proc->cost_ref) co_await run_lua(proc->cost_ref, t, true);
    chain.pop_back();
  }
  // 겹친다: 이전 루리그와 그 아래 카드가 새 루리그 아래로
  const CardIdx base = occupant(z);
  // 다운 상태에서 그로우하면 다운 상태로(SP32-011 FAQ 1: 동결로 업하지 않은 루리그도)
  const uint32_t down = state.cards.get(base).flags & CF_DOWN;
  move_card(next, z, REASON_RULE, p);
  state.stack_on(base, next);
  if (down) set_flags(next, state.cards.get(next).flags | CF_DOWN);
  // 센터로 장에 나오면 코인 아이콘만큼(PR-322 FAQ)
  if (state.zones.get(z).kind == ZoneKind::LrigCenter) {
    gain_coin(p, data(text_of(next)).coin);
    center_grew_turn_[p] = turn_count + 1;
  }
  ++players[p].grows_this_turn;
  Event ev;
  ev.code = EVENT_GROW;
  ev.cards = {next};
  ev.player = p;
  ev.reason_player = p;
  raise(ev);
  co_return true;
}

Task<std::vector<CardIdx>> Duel::pay_ena(PlayerId p, const std::string& cost, bool cancelable, EffectId for_effect) {
  const auto sym = parse_ena_cost(cost);
  if (sym.empty()) co_return std::vector<CardIdx>{};
  const auto srcs = pay_sources(p, for_effect);
  std::vector<CardIdx> cands;
  bool multi = false;
  for (const PaySource& s : srcs) {
    cands.push_back(s.card);
    multi |= s.multi_max > 1;
  }
  const auto n = static_cast<uint32_t>(sym.size());
  Request r = cards_req(p, HINT_PAY_ENA, cands, multi ? 1 : n, n);
  r.cancelable = cancelable;
  std::map<uint64_t, uint32_t> via_left;  // EFFECT_PAY_AS_ENA: 효과마다 이 턴에 더 낼 수 있는 장수
  for (const PaySource& s : srcs)
    if (s.via)
      effects.for_each([&](Effect& e) {
        if (e.code == EFFECT_PAY_AS_ENA && pay_as_ena_key(e) == s.via) via_left[s.via] = pay_as_ena_left(e);
      });
  r.check = [sym, srcs, via_left](const std::vector<uint32_t>& picks, Retry& why) {
    std::vector<PaySource> picked;
    std::map<uint64_t, uint32_t> per_via;
    for (uint32_t c : picks)
      for (const PaySource& s : srcs)
        if (s.card == c) {
          picked.push_back(s);
          if (s.via && ++per_via[s.via] > via_left.at(s.via)) {
            why = {WX_RETRY_AS_ENA_LIMIT};
            return false;
          }
        }
    if (picked.size() == picks.size() && pay_exact(sym, picked)) return true;
    why = {WX_RETRY_ENA_COLOR};
    return false;
  };
  Response res = co_await ask(std::move(r));
  co_return std::vector<CardIdx>(res.picks.begin(), res.picks.end());
}

// 용어집: メインフェイズ, リムーブする
Task<> Duel::main_phase() {
  if (skipped(turn_player, PHASE_MAIN)) co_return;
  enter_phase(PHASE_MAIN);
  // 「メインフェイズ開始時」
  Event start;
  start.code = EVENT_PHASE_START + PHASE_MAIN;
  start.player = turn_player;
  raise(start);
  if (!pending_[0].empty() || !pending_[1].empty()) co_await resolve();
  end_main_requested_ = false;
  for (;;) {
    // 「このメインフェイズを終了する」(WXK06-078): 처리 중이던 효과가 끝나면 바로 어택 페이즈로
    if (end_main_requested_) {
      end_main_requested_ = false;
      break;
    }
    actions_.clear();
    std::vector<CardIdx> removable;
    for (ZoneId z : state.zones.in_group(turn_player, ZG_FIELD)) {
      const ZoneKind k = state.zones.get(z).kind;
      if (k != ZoneKind::Signi && k != ZoneKind::Cheer) continue;
      if (CardIdx c = occupant(z); c != kNoCard && !(type_of(c) & TYPE_RESONA) && !move_blocked(c, LOCATION_TRASH, REASON_COST, turn_player))
        removable.push_back(c);
    }
    const auto hand = state.zones.get(state.zones.find(turn_player, ZoneKind::Hand)).cards;
    for (CardIdx c : hand)
      for (ZoneId z : state.zones.zones_of(turn_player, ZoneKind::Signi))
        if (can_play_signi(c, z)) actions_.push_back({ActionKind::PlaySigni, c, z, kNoEffect, turn_player});
    if (!removed_this_turn_ && !removable.empty() && !player_affected(turn_player, EFFECT_NO_REMOVE))
      actions_.push_back({ActionKind::Remove, kNoCard, kNoZone, kNoEffect, turn_player});
    // 키: 루리그 덱에서 코스트를 내고 키 존에(용어집: キー, faq.txt 「メインフェイズ」 3)
    for (CardIdx c : state.zones.get(state.zones.find(turn_player, ZoneKind::LrigDeck)).cards)
      if ((type_of(c) & TYPE_KEY) && can_play_key(turn_player, c))
        actions_.push_back({ActionKind::PlayKey, c, state.zones.find(turn_player, ZoneKind::Key), kNoEffect, turn_player});
    for (const Action& a : usable_actions(turn_player, TIMING_MAIN)) actions_.push_back(a);
    actions_.push_back({ActionKind::EndPhase, kNoCard, kNoZone, kNoEffect, turn_player});
    if (actions_.size() == 1 && !cfg_.always_ask) break;

    Request r;
    r.type = ReqType::SelectAction;
    r.player = turn_player;
    r.hint = HINT_MAIN;
    for (uint32_t i = 0; i < actions_.size(); ++i) r.options.push_back(i);
    Response res = co_await ask(std::move(r));
    const Action a = actions_[res.picks[0]];
    actions_.clear();
    if (a.kind == ActionKind::EndPhase) break;
    if (a.kind == ActionKind::PlaySigni) {
      if (co_await pick_rise(a.card, a.zone, turn_player, true)) {
        if (const std::string cost = zone_lock_cost(turn_player, a.zone); !cost.empty())
          for (CardIdx x : co_await pay_ena(turn_player, cost)) move_card(x, paid_to(x), REASON_COST, turn_player);
        move_card(a.card, a.zone, REASON_RULE, turn_player);
      }
    } else if (a.kind == ActionKind::Remove) {
      Response pick = co_await ask(
          cards_req(turn_player, HINT_REMOVE, removable, 1, static_cast<uint32_t>(removable.size())));
      for (uint32_t c : pick.picks)
        move_card(c, state.zones.find(state.cards.get(c).owner, ZoneKind::Trash), REASON_RULE, turn_player);
      removed_this_turn_ = true;
    } else if (a.kind == ActionKind::UseCard || a.kind == ActionKind::UseAbility || a.kind == ActionKind::Grow ||
               a.kind == ActionKind::PlayKey || a.kind == ActionKind::PlayResona) {
      co_await use(a);
    }
    co_await resolve();
  }
  actions_.clear();
}

// 용어집: アタックフェイズ, シグニアタックステップ, バトル, ルリグアタックステップ, ガード
Task<> Duel::attack_phase() {
  if (turn_player == first_player && turn_count == 1) co_return;  // 선공 1턴째는 건너뛴다
  if (skipped(turn_player, PHASE_ATTACK)) co_return;
  end_attack_requested_ = false;
  enter_phase(PHASE_ATTACK);
  const PlayerId tp = turn_player, opp = opponent(tp);

  // 프리어택 스텝: 「アタックフェイズ開始時」
  Event start;
  start.code = EVENT_PHASE_START + PHASE_ATTACK;
  start.player = tp;
  raise(start);
  co_await resolve();
  // 프리어택 스텝 → 디펜스 스텝: 【アタックフェイズ】 아츠·능력(faq.txt 「アタックフェイズ」)
  co_await use_window(tp, TIMING_ATTACK, HINT_PRE_ATTACK);
  co_await use_window(opp, TIMING_ATTACK, HINT_DEFENSE);

  // 시그니 어택 스텝(「シグニアタックステップをスキップする」면 없다)
  uint32_t signi_attacks = 0;
  step = STEP_SIGNI_ATTACK;
  for (;;) {
    if (end_attack_requested_ || skipped(tp, STEP_SIGNI_ATTACK)) break;
    // 플레이어에 건 EFFECT_ATTACK_COUNT: 「各シグニアタックステップにシグニで合計N度しかアタックできない」(WX13-005A).
    // label 1이면 턴 전체(추가 어택 페이즈 포함, WX25-P2-TK02 FAQ 2)
    if (effects.seen(EFFECT_ATTACK_COUNT)) {
      bool stop = false;
      for (Effect* e : player_effects(tp, EFFECT_ATTACK_COUNT))
        if (player_form(*e))
          stop |= static_cast<int64_t>(e->label == 1 ? signi_attacks_this_turn_ : signi_attacks) >= eval_value(*e, kNoCard);
      if (stop) break;
    }
    std::vector<CardIdx> attackers;
    for (ZoneId z : state.zones.zones_of(tp, ZoneKind::Signi))
      if (CardIdx c = occupant(z); c != kNoCard && (!(state.cards.get(c).flags & CF_DOWN) || has_keyword(c, EFFECT_ATTACK_DOWN)) &&
                                   can_attack(c) && attack_cost_ok(c))
        attackers.push_back(c);
    // 치어 존의 시그니도 어택한다(용어집: チアゾーン 4)
    if (CardIdx c = occupant(state.zones.find(tp, ZoneKind::Cheer));
        c != kNoCard && !(state.cards.get(c).flags & CF_DOWN) && can_attack(c) && attack_cost_ok(c))
      attackers.push_back(c);
    if (attackers.empty()) break;
    // 「可能ならばアタックしなければならない」 시그니가 어택할 수 있으면 스텝을 끝낼 수 없다(WD07-004 FAQ 1).
    // 어택 코스트를 내야 하면 강제가 아니다(WXDi-P06-042 FAQ 3). label 1 = 「他のシグニより先に」: 그것들이 먼저(FAQ 2)
    auto forced = [&](CardIdx c) {
      if (!has_keyword(c, EFFECT_MUST_ATTACK)) return false;
      const auto [ena, discard] = attack_cost(c);
      return ena.empty() && !discard;
    };
    const bool must = std::any_of(attackers.begin(), attackers.end(), forced);
    std::vector<CardIdx> first;
    for (CardIdx c : attackers)
      if (forced(c))
        for (Effect* e : affecting(c, EFFECT_MUST_ATTACK))
          if (e->label == 1) {
            first.push_back(c);
            break;
          }
    Response r = co_await ask(cards_req(tp, HINT_ATTACK_SIGNI, first.empty() ? attackers : first, must ? 1 : 0, 1));
    if (r.picks.empty()) break;
    const CardIdx a = r.picks[0];
    // 어택 코스트를 낸다(「…を支払わないかぎりアタックできない」)
    if (const auto [ena, discard] = attack_cost(a); !ena.empty() || discard) {
      for (CardIdx c : co_await pay_ena(tp, ena)) move_card(c, paid_to(c), REASON_COST, tp);
      if (discard) {
        const auto hand = state.zones.get(state.zones.find(tp, ZoneKind::Hand)).cards;
        Response d = co_await ask(cards_req(tp, HINT_DISCARD, hand, discard, discard));
        for (uint32_t c : d.picks) move_card(c, state.zones.find(tp, ZoneKind::Trash), REASON_COST | REASON_DISCARD, tp);
      }
    }
    // 「アタックする場合、代わりに…してアタックし」: 어택 선언에 붙어 먼저 처리한다
    if (effects.seen(EFFECT_ATTACK_DECLARE))
      for (Effect* e : affecting(a, EFFECT_ATTACK_DECLARE))
        if (e->operation_ref) {
          Pending t;
          t.effect = e->id;
          t.handler = a;
          t.player = tp;
          co_await run_lua(e->operation_ref, t, false);
        }
    const ObjId oid = state.cards.get(a).oid;
    // 옆 존에도 어택할지는 어택할 때 정한다. 그 뒤 능력을 잃어도 그대로(WD20-009 FAQ 2, WX19-027 FAQ)
    const ZoneId neighbor = co_await attack_neighbor(a, tp);
    const ZoneId target = neighbor == kNoZone ? co_await attack_zone(a, tp) : kNoZone;
    attack_target_ = target;
    const bool was_up = !(state.cards.get(a).flags & CF_DOWN);  // 「ダウン状態でもアタックできる」면 이미 다운
    set_flags(a, state.cards.get(a).flags | CF_DOWN);
    if (was_up) note_down(a);
    ++attacked_[oid];
    ++attacks_this_turn_;
    attacking = a;
    msg_attack(a);
    ++signi_attacks;
    ++signi_attacks_this_turn_;
    attack_negated = next_attack_negated(true);
    extra_attackers_.clear();
    Event ev;
    ev.code = EVENT_ATTACK;
    ev.cards = {a};
    ev.player = tp;
    ev.reason_player = tp;
    raise(ev);
    // 정면의 【トラップ】: 방어하는 쪽의 트리거(용어집: トラップ)
    if (const ZoneId f = state.zones.front(state.cards.get(a).zone); f != kNoZone && state.zones.get(f).layer(kLayerTrap) != kNoCard) {
      Pending tp_open;
      tp_open.builtin = Builtin::TrapOpen;
      tp_open.handler = state.zones.get(f).layer(kLayerTrap);
      tp_open.player = state.zones.get(f).owner;
      tp_open.trap_oid = state.cards.get(tp_open.handler).oid;
      pending_[tp_open.player].push_back(std::move(tp_open));
    }
    // 어택으로 크로스한 시그니가 모두 다운이면 《ヘブン》. 「アタックしたとき」와 같은 때라 순서는 고른다(용어집: ヘブン 2)
    const std::vector<CardIdx> crossed = cross_group(a);
    if (!crossed.empty() &&
        std::all_of(crossed.begin(), crossed.end(), [&](CardIdx c) { return (state.cards.get(c).flags & CF_DOWN) != 0; })) {
      ev.code = EVENT_HEAVEN;
      ev.cards = crossed;
      raise(ev);
    }
    co_await resolve();
    // 「アタックしたとき」 처리 중 어택한 시그니가 장을 떠나면 배틀·데미지 없음(WXDi-P08-080 FAQ 1).
    // 「アタックしているシグニとして場に出す」로 나온 시그니는 【出】을 처리한 뒤 배틀·데미지(WDK-F03-15 FAQ 2)
    std::vector<CardIdx> battling;
    if (state.cards.get(a).oid == oid && !attack_negated) battling.push_back(a);
    for (auto [c, o] : std::exchange(extra_attackers_, {}))
      if (state.cards.get(c).oid == o && (location_of(c) & LOCATION_SIGNI)) battling.push_back(c);
    for (CardIdx x : battling) {
      co_await signi_battle(x, tp, x == a ? neighbor : kNoZone, x == a ? target : kNoZone);
      co_await resolve();
    }
    // 「そのアタック終了時」: 배틀·데미지와 그로 트리거한 것까지 다 처리한 뒤(WX14-018 FAQ 3)
    Event fin;
    fin.code = EVENT_ATTACK_END;
    fin.cards = {a};
    fin.player = tp;
    raise(fin);
    co_await resolve();
    attack_target_ = kNoZone;
    reset_attack();  // 「そのアタックの間」
  }
  if (!end_attack_requested_) {
    step = STEP_LRIG_ATTACK;
    // 「ルリグアタックステップ開始時」(WXK01-038)
    if (!skipped(tp, STEP_LRIG_ATTACK)) {
      Event ls;
      ls.code = EVENT_LRIG_ATTACK_STEP;
      ls.player = tp;
      raise(ls);
      co_await resolve();
    }
    co_await lrig_attack_step(tp, opp);
  }
  step = 0;
  // 「アタックフェイズ終了時」: 「このアタックフェイズを終了する」로 끝나도
  Event fin;
  fin.code = EVENT_PHASE_END + PHASE_ATTACK;
  fin.player = tp;
  raise(fin);
  co_await resolve();
}

// 코어가 직접 장에서 옮기는 이동(배틀·룰 처리)의 「場を離れる場合、代わりに…してもよい」(EFFECT_LEAVE_GUARD).
// 배틀이면 label 2·3, 룰 처리면 label 3(원인을 가리지 않는 대체). 처리는 SetOperation(e, tp, eg = 떠나려던 카드). 대신했으면 true
Task<bool> Duel::ask_leave_guard(CardIdx d, bool battle) {
  if (!effects.seen(EFFECT_LEAVE_GUARD) || !(location_of(d) & LOCATION_SZONE)) co_return false;
  if (std::find(guarding_.begin(), guarding_.end(), d) != guarding_.end()) co_return false;
  for (EffectId gid : leave_guards(d)) {
    const Effect* ge = effects.get(gid);
    if (!ge || !(ge->label == 3 || (battle && ge->label == 2))) continue;
    const PlayerId gp = state.cards.get(ge->handler).controller;
    Request yr;
    yr.type = ReqType::YesNo;
    yr.player = gp;
    yr.hint = HINT_SCRIPT;
    yr.options = {0, 1};
    yr.source = ge->handler;
    yr.source_desc = desc_of(gid);
    if (!(co_await ask(std::move(yr))).picks[0]) continue;
    if (ge->operation_ref) {
      Pending t;
      t.effect = gid;
      t.handler = ge->handler;
      t.player = gp;
      t.event.cards = {d};
      chain.push_back(ActCtx{gid, gp, ge->handler, {}, false});
      guarding_.push_back(d);
      co_await run_lua(ge->operation_ref, t, false);
      guarding_.pop_back();
      chain.pop_back();
    }
    co_return true;
  }
  co_return false;
}

// 대신하면 바니시가 아니다: 【ランサー】도 트리거하지 않는다(용어집: ランサー 例１). 여러 개면 컨트롤러가 하나를 고른다
Task<bool> Duel::replace_banish(CardIdx c, uint32_t reason, EffectId re) {
  const Effect* rsrc = effects.get(re);
  if (!(location_of(c) & LOCATION_SZONE) || move_blocked(c, LOCATION_ENA, reason | REASON_BANISH, rsrc ? effect_player(*rsrc) : kNoPlayer))
    co_return false;
  if (const Effect* src = effects.get(re); src && (reason & REASON_EFFECT) && (immune(c, *src) || banish_immune(c, *src)))
    co_return false;
  std::vector<EffectId> opts;  // kNoEffect = 【チャーム】
  std::vector<uint32_t> descs;
  bool forced = false;
  if (can_charm_guard(c, reason, re)) {
    opts.push_back(kNoEffect);
    descs.push_back(desc_of(affecting(c, EFFECT_CHARM_GUARD).front()->id));
  }
  if (effects.seen(EFFECT_BANISH_REPLACE))
    for (Effect* e : affecting(c, EFFECT_BANISH_REPLACE)) {
      if (std::find(replacing_.begin(), replacing_.end(), e->id) != replacing_.end()) continue;
      if (e->value_ref && !call_filter(e->value_ref, e->id, c)) continue;
      opts.push_back(e->id);
      descs.push_back(desc_of(e->id));
      forced |= (e->property & EFFECT_FLAG_REPLACE_FORCED) != 0;
    }
  if (opts.empty()) co_return false;
  const PlayerId p = state.cards.get(c).controller;
  if (!forced) {
    Request r;
    r.type = ReqType::YesNo;
    r.player = p;
    r.hint = HINT_SCRIPT;
    r.options = {0, 1};
    r.source = c;
    r.source_desc = descs.size() == 1 ? descs[0] : 0;
    if (!(co_await ask(std::move(r))).picks[0]) co_return false;
  }
  size_t pick = 0;
  if (opts.size() > 1) {
    Request r;
    r.type = ReqType::SelectOption;
    r.player = p;
    r.hint = HINT_SCRIPT;
    r.source = c;
    for (size_t i = 0; i < opts.size(); ++i) r.options.push_back(static_cast<uint32_t>(i));
    r.option_descs = descs;
    pick = (co_await ask(std::move(r))).picks[0];
  }
  if (opts[pick] == kNoEffect) {
    charm_trash(c);
    co_return true;
  }
  const Effect& e = *effects.get(opts[pick]);
  Pending t;
  t.effect = e.id;
  t.handler = e.handler;
  t.player = e.handler != kNoCard ? state.cards.get(e.handler).controller : e.owner_player;
  t.event.cards = {c};
  t.event.player = p;
  t.event.reason = reason;
  if (e.operation_ref) {
    // 대신하는 행동의 바니시도 다른 대체 효과로 대신할 수 있다(WX12-024 FAQ 5)
    replacing_.push_back(t.effect);
    chain.push_back(ActCtx{t.effect, t.player, t.handler, {}, false});
    co_await run_lua(e.operation_ref, t, false);
    chain.pop_back();
    replacing_.pop_back();
  }
  co_return true;
}

Task<ZoneId> Duel::attack_neighbor(CardIdx a, PlayerId tp) {
  if (!has_keyword(a, EFFECT_ATTACK_NEIGHBOR)) co_return kNoZone;
  const ZoneId front = state.zones.front(state.cards.get(a).zone);
  if (front == kNoZone) co_return kNoZone;
  std::vector<ZoneId> zones;
  for (ZoneId z : state.zones.adjacent(front))
    if (state.zones.get(z).kind == ZoneKind::Signi && !state.zones.get(z).absent) zones.push_back(z);
  if (zones.empty()) co_return kNoZone;
  Request r;
  r.type = ReqType::YesNo;
  r.player = tp;
  r.hint = HINT_SCRIPT;
  r.options = {0, 1};
  r.source = a;
  r.source_desc = desc_of(affecting(a, EFFECT_ATTACK_NEIGHBOR).front()->id);
  Response yes = co_await ask(std::move(r));
  if (!yes.picks[0]) co_return kNoZone;
  if (zones.size() == 1) co_return zones[0];
  Request z;
  z.type = ReqType::SelectOption;
  z.player = tp;
  z.hint = HINT_ZONE;
  z.options.assign(zones.begin(), zones.end());
  z.source = a;
  Response res = co_await ask(std::move(z));
  co_return static_cast<ZoneId>(res.picks[0]);
}

Task<ZoneId> Duel::attack_zone(CardIdx a, PlayerId tp) {
  // 치어 존의 시그니: 정면이 없어 상대 시그니 존 하나를 골라 어택한다. 비어 있으면 아무 일도 없다(용어집: チアゾーン 4)
  if (state.zones.get(state.cards.get(a).zone).kind == ZoneKind::Cheer) {
    Request z;
    z.type = ReqType::SelectOption;
    z.player = tp;
    z.hint = HINT_ZONE;
    for (ZoneId s : state.zones.zones_of(opponent(tp), ZoneKind::Signi))
      if (!state.zones.get(s).absent) z.options.push_back(s);
    if (z.options.empty()) co_return kNoZone;
    z.source = a;
    Response res = co_await ask(std::move(z));
    co_return static_cast<ZoneId>(res.picks[0]);
  }
  // 「対戦相手のシグニが正面にアタックする場合、代わりにこのシグニのあるシグニゾーンにアタックする」(WXDi-CP02-TK01A ペロロ人形)
  if (effects.seen(EFFECT_REDIRECT_ATTACK)) {
    std::vector<ZoneId> redirs;
    for (ZoneId z : state.zones.zones_of(opponent(tp), ZoneKind::Signi))
      if (CardIdx occ = occupant(z); occ != kNoCard && has_keyword(occ, EFFECT_REDIRECT_ATTACK)) redirs.push_back(z);
    if (redirs.size() == 1) co_return redirs[0];
    if (redirs.size() > 1) {
      Request z;
      z.type = ReqType::SelectOption;
      z.player = tp;
      z.hint = HINT_ZONE;
      z.options.assign(redirs.begin(), redirs.end());
      z.source = a;
      Response res = co_await ask(std::move(z));
      co_return static_cast<ZoneId>(res.picks[0]);
    }
  }
  if (!effects.seen(EFFECT_ATTACK_ZONE) || !has_keyword(a, EFFECT_ATTACK_ZONE)) co_return kNoZone;
  const ZoneId front = state.zones.front(state.cards.get(a).zone);
  if (front == kNoZone) co_return kNoZone;
  // 하나라도 「正面以外」면 그쪽(넓은 쪽)
  bool any = false;
  for (Effect* e : affecting(a, EFFECT_ATTACK_ZONE))
    if (eval_value(*e, a) != 1) any = true;
  std::vector<ZoneId> zones;
  const auto adj = state.zones.adjacent(front);
  for (ZoneId z : state.zones.zones_of(opponent(tp), ZoneKind::Signi))
    if (z != front && !state.zones.get(z).absent && (any || std::find(adj.begin(), adj.end(), z) != adj.end())) zones.push_back(z);
  if (zones.empty()) co_return kNoZone;
  Request r;
  r.type = ReqType::YesNo;
  r.player = tp;
  r.hint = HINT_SCRIPT;
  r.options = {0, 1};
  r.source = a;
  r.source_desc = desc_of(affecting(a, EFFECT_ATTACK_ZONE).front()->id);
  Response yes = co_await ask(std::move(r));
  if (!yes.picks[0]) co_return kNoZone;
  Request z;
  z.type = ReqType::SelectOption;
  z.player = tp;
  z.hint = HINT_ZONE;
  z.options.assign(zones.begin(), zones.end());
  z.source = a;
  Response res = co_await ask(std::move(z));
  co_return static_cast<ZoneId>(res.picks[0]);
}

Task<> Duel::signi_battle(CardIdx a, PlayerId tp, ZoneId neighbor, ZoneId target) {
  const PlayerId opp = opponent(tp);
  // 치어 존에서는 상대에게 직접 어택하지 않는다(용어집: チアゾーン 4)
  if (target == kNoZone && state.zones.get(state.cards.get(a).zone).kind == ZoneKind::Cheer) co_return;
  {
    // 【アサシン】: 정면에 시그니가 없는 것처럼(용어집: アサシン)
    // 정면 이외의 존에 어택했으면 그 존의 시그니와 배틀하고, 없으면 아무 일도 없다(WX15-037 FAQ 1)
    const ZoneId front = target != kNoZone ? target : state.zones.front(state.cards.get(a).zone);
    const CardIdx front_card = front != kNoZone ? occupant(front) : kNoCard;
    // 「【アサシン（パワー10000以下のシグニ）】」: 값 함수가 있으면 정면 시그니가 그 조건일 때만(WX25-P1-044)
    const bool assassin = target == kNoZone && front_card != kNoCard && lancer_hits(a, front_card, EFFECT_ASSASSIN);
    // 「このシグニは、正面にアタックしている対戦相手のシグニとバトルしない」(WX25-P1-TK6): 배틀 없이 데미지(FAQ 2: 자기가 어택할 때는 배틀한다)
    const bool no_block = target == kNoZone && front_card != kNoCard && effects.seen(EFFECT_NO_BLOCK) && has_keyword(front_card, EFFECT_NO_BLOCK);
    const CardIdx def = assassin || no_block ? kNoCard : front_card;
    // 옆 존의 시그니와는 【アサシン】이어도 배틀한다(WX19-027 FAQ). 두 배틀은 동시라 파워를 먼저 다 본다
    std::vector<CardIdx> sides;
    if (neighbor != kNoZone) sides.push_back(occupant(neighbor));
    // 「正面に加えてその両隣のシグニゾーンにもアタックする」(WXK04-070): 정면 존의 양옆 모두. 【アサシン】은 정면에만(FAQ 6)
    if (target == kNoZone && neighbor == kNoZone && effects.seen(EFFECT_ATTACK_BOTH_SIDES) && has_keyword(a, EFFECT_ATTACK_BOTH_SIDES))
      if (const ZoneId f = state.zones.front(state.cards.get(a).zone); f != kNoZone)
        for (ZoneId z : state.zones.adjacent(f))
          if (state.zones.get(z).kind == ZoneKind::Signi && !state.zones.get(z).absent) sides.push_back(occupant(z));
    std::vector<CardIdx> foes;
    if (def != kNoCard) foes.push_back(def);
    for (CardIdx d : sides)
      if (d != kNoCard) foes.push_back(d);
    // 「バトルしたとき」: 배틀이 정해졌을 때 트리거하고, 처리한 뒤에 실제로 배틀한다(WX25-CP1-081 FAQ, WXK11-022 FAQ 3).
    // 그 사이에 장을 떠난 시그니는 배틀하지 않는다. 어택한 시그니가 떠났으면 배틀도 데미지도 없다
    if (!foes.empty()) {
      std::vector<std::pair<CardIdx, ObjId>> keep{{a, state.cards.get(a).oid}};
      for (CardIdx d : foes) keep.emplace_back(d, state.cards.get(d).oid);
      std::vector<CardIdx> all{a};
      all.insert(all.end(), foes.begin(), foes.end());
      for (CardIdx c : all) {
        Event bt;
        bt.code = EVENT_BATTLE;
        bt.cards = {c};
        bt.player = state.cards.get(c).controller;
        bt.source = battler = c == a ? foes.front() : a;
        raise(bt);
        battler = kNoCard;
      }
      co_await resolve();
      auto stayed = [&](CardIdx c) {
        for (auto [k, oid] : keep)
          if (k == c) return state.cards.get(c).oid == oid && (location_of(c) & LOCATION_SZONE);
        return false;
      };
      if (!stayed(a)) co_return;
      std::erase_if(foes, [&](CardIdx d) { return !stayed(d); });
    }
    const int32_t ap = power_of(a);
    std::vector<std::pair<CardIdx, int32_t>> defs;
    for (CardIdx d : foes) defs.emplace_back(d, power_of(d));
    const bool shoot = has_keyword(a, EFFECT_SHOOT);
    std::vector<CardIdx> lost;
    // 「バトル終了時」: 배틀로 떠나도 그 직전의 능력으로 트리거한다(WX04-099)
    std::vector<std::pair<CardIdx, std::vector<EffectId>>> fought;
    if (!defs.empty()) fought.emplace_back(a, active_single_triggers(a));
    for (auto [d, dp] : defs) fought.emplace_back(d, active_single_triggers(d));
    for (auto [d, dp] : defs) {
      msg_battle(a, d, ap, dp);
      // 「バニッシュされない」도 배틀 때 정한다(한쪽이 떠나 조건이 풀려도 동시라 그대로)
      if (ap < dp || banish_blocked(d, REASON_BATTLE, state.cards.get(a).controller)) continue;
      if (!co_await replace_banish(d, REASON_BATTLE)) lost.push_back(d);  // 대체하면 바니시가 아니라 【ランサー】도 없다
    }
    for (CardIdx d : lost) co_await choose_redirect(d, shoot ? LOCATION_TRASH : LOCATION_ENA, REASON_BATTLE | REASON_BANISH, tp, a);
    // 【ランサー】의 조건(「パワー5000以下のシグニ」)은 바니시하기 전, 같이 바니시되는 시그니 모두에 대해 본다
    std::vector<std::pair<bool, bool>> lancers;
    for (CardIdx d : lost) {
      const bool s = lancer_hits(a, d, EFFECT_S_LANCER);
      lancers.emplace_back(s, s || lancer_hits(a, d, EFFECT_LANCER));
    }
    for (size_t i = 0; i < lost.size(); ++i) {
      const CardIdx d = lost[i];
      const auto [s_lancer, lancer] = lancers[i];
      // 배틀로 장을 떠나는 것의 대체(EFFECT_LEAVE_GUARD label 2·3, WXDi-CP02-TK01A ペロロ人形 FAQ 5: 바니시는 되고 이동만 대체 → 【ランサー】 발동, 용어집: ランサー 例２)
      bool stay = false;
      if (effects.seen(EFFECT_LEAVE_GUARD)) {
        stay = co_await ask_leave_guard(d, true);
      }
      // 【ランサー】는 트리거 능력. 여러 개여도 1장(용어집: ランサー). 「バニッシュされない」로 바니시되지 않으면 트리거하지 않는다(룰 해설 171222)
      // 【Ｓランサー】와 같이 있으면 【Ｓランサー】 1번(용어집: Sランサー). 2체를 바니시하면 2번(WD20-009 FAQ 3)
      if (banish(d, REASON_BATTLE, tp, kNoEffect, a, shoot, stay) && lancer) {
        Pending l;
        l.builtin = s_lancer ? Builtin::SLancer : Builtin::LancerCrush;
        l.handler = a;
        l.player = tp;
        pending_[tp].push_back(l);
      }
    }
    for (auto& [c, before] : fought) {
      Event bt;
      bt.code = EVENT_BATTLE_END;
      bt.cards = {c};
      bt.player = state.cards.get(c).controller;
      bt.source = battler = c == a ? (defs.empty() ? kNoCard : defs.front().first) : a;
      collect(bt, &before);
      battler = kNoCard;
    }
    bool hit = def == kNoCard && target == kNoZone;
    // 「シグニのないシグニゾーンにアタックする場合…ダメージを与える」(WX16-021): 빈 존을 어택했으면(옆 존도) 데미지. 몇 개여도 한 번(FAQ 5)
    if (!hit && effects.seen(EFFECT_EMPTY_ZONE_DAMAGE)) {
      const bool empty_target = target != kNoZone && def == kNoCard;
      bool empty_side = false;
      if (neighbor != kNoZone && occupant(neighbor) == kNoCard) empty_side = true;
      if (empty_target || empty_side)
        for (Effect* e : player_effects(tp, EFFECT_EMPTY_ZONE_DAMAGE))
          if (!e->target_ref || call_filter(e->target_ref, e->id, a)) {
            hit = true;
            break;
          }
    }
    if (hit) {
      // 정면 존이 지워졌어도 데미지(WXK03-005 FAQ 4). 【ダブルクラッシュ】는 몇 개여도 2장(용어집)
      // 「それはこのアタックでダメージを与えない」
      if (!has_keyword(a, EFFECT_NO_ATTACK_DAMAGE)) {
        attack_hit_ = true;
        co_await damage(opp, crush_count(a), tp, a);
        attack_hit_ = false;
      }
    }
  }
}

// 공통 선택지(tools/strings.json의 _common) 번호 → 효과 설명 번호(script/utility.lua aux.SysString)
static uint32_t sys_string(uint32_t n) { return (999990 + n / 16) * 32 + n % 16; }

Task<bool> Duel::prevent_damage(PlayerId p, PlayerId by, CardIdx src) {
  // 「ダメージを受けない」(EFFECT_NO_DAMAGE): SetTarget = 데미지를 주는 카드 필터, value(e, src, by, attack, p) = 그 밖의 조건(aux.DAMAGE).
  // 계속되는 것(횟수 제한 없음)이 맞으면 그것으로 막는다(아무것도 잃지 않는다). 없으면 한 번 쓰는 것(「次に」 EFFECT_FLAG_NEXT_USE·
  // 횟수 제한·【シグニバリア】·【ルリグバリア】) 중 데미지를 받는 플레이어가 하나를 고른다(WX25-CP1-006 FAQ 3, WXDi-P12-001 FAQ 1·3)
  const bool attack = src != kNoCard && src == attacking;
  std::vector<Effect*> once;
  if (effects.seen(EFFECT_NO_DAMAGE))
    for (Effect* e : player_effects(p, EFFECT_NO_DAMAGE)) {
      if (e->target_ref && (src == kNoCard || !call_filter(e->target_ref, e->id, src))) continue;
      if (e->value_ref && !call_damage_filter(e->value_ref, e->id, src, by, attack, p)) continue;
      if (!count_ok(*e)) continue;
      if (!(e->property & EFFECT_FLAG_NEXT_USE) && !e->count_limit) {
        count_use(*e);
        co_return true;
      }
      once.push_back(e);
    }
  // 배리어: 그 종류(시그니·루리그)에게서 받는 데미지(효과·어택 모두)
  int k = -1;
  if (src != kNoCard) {
    const uint32_t t = type_of(src);
    k = (t & TYPE_SIGNI) ? 0 : (t & (TYPE_LRIG | TYPE_ASSIST_LRIG)) ? 1 : -1;
  }
  const bool barrier = k >= 0 && players[p].barriers[k] > 0;
  if (once.empty() && !barrier) co_return false;
  size_t pick = 0;
  if (once.size() + (barrier ? 1 : 0) > 1) {
    Request r;
    r.type = ReqType::SelectOption;
    r.player = p;
    r.hint = HINT_MODE;
    for (size_t i = 0; i < once.size(); ++i) {
      r.options.push_back(static_cast<uint32_t>(i));
      r.option_cards.push_back(once[i]->handler);
      r.option_descs.push_back(once[i]->desc);
    }
    if (barrier) {
      r.options.push_back(static_cast<uint32_t>(once.size()));
      r.option_cards.push_back(kNoCard);
      r.option_descs.push_back(sys_string(k == 0 ? 21 : 22));  // SIGNI_BARRIER·LRIG_BARRIER
    }
    pick = (co_await ask(std::move(r))).picks[0];
  }
  if (pick < once.size()) {
    Effect* e = once[pick];
    count_use(*e);
    // 막았을 때 하는 일(SetOperation, 「代わりにダメージを受けず、…を得る」 WXDi-D07-007)
    if (e->operation_ref) {
      Pending t;
      t.effect = e->id;
      t.handler = e->handler;
      t.player = p;
      const EffectId id = e->id;
      co_await run_lua(e->operation_ref, t, false);
      e = effects.get(id);
    }
    if (e && (e->property & EFFECT_FLAG_NEXT_USE)) delete_effect(e->id);
    co_return true;
  }
  --players[p].barriers[k];
  msg_barrier(p);
  co_return true;
}

bool Duel::cannot_crush(PlayerId p, bool damage) {
  for (Effect* e : player_effects(p, EFFECT_CANNOT_CRUSH))
    if (!damage || e->value != CRUSH_NON_DAMAGE) return true;
  return false;
}

// 크러시되어 체크 존에 있던 카드를 에나로. CF_CRUSH_REFILL이면 대신 트래시 + 덱 위 1장을 라이프 클로스에(WD06-009, WD06-001 FAQ 1)
void Duel::crushed_to_ena(CardIdx c) {
  Card& card = state.cards.get(c);
  if (!(card.flags & CF_CRUSH_REFILL)) {
    move_card(c, state.zones.find(card.owner, ZoneKind::Ena), REASON_RULE, kNoPlayer);
    return;
  }
  card.flags &= ~CF_CRUSH_REFILL;
  const PlayerId p = card.owner;
  move_card(c, state.zones.find(p, ZoneKind::Trash), REASON_EFFECT, p);
  if (CardIdx top = top_of(state.zones.find(p, ZoneKind::MainDeck)); top != kNoCard)
    move_card(top, state.zones.find(p, ZoneKind::LifeCloth), REASON_EFFECT, p);
}

// 「…のシグニで【ガード】ができない」: SetTarget(e, c)이 맞는 카드로는 가드할 수 없다. SetTarget이 없으면 가드 자체를 할 수 없다(guard_banned)
bool Duel::cannot_guard(PlayerId p, CardIdx c) {
  for (Effect* e : player_effects(p, EFFECT_CANNOT_GUARD))
    if (!e->target_ref || call_filter(e->target_ref, e->id, c)) return true;
  return false;
}

bool Duel::guard_banned(PlayerId p) {
  for (Effect* e : player_effects(p, EFFECT_CANNOT_GUARD))
    if (!e->target_ref) return true;
  return false;
}

// EFFECT_GUARD_COST 중 label이 kind인 것의 값 합(겹치면 더한다)
int32_t Duel::guard_cost(PlayerId p, int64_t kind) {
  int32_t n = 0;
  for (Effect* e : player_effects(p, EFFECT_GUARD_COST))
    if (e->label == kind) n += std::max(0, eval_value(*e, kNoCard));
  return n;
}

Task<> Duel::lrig_attack_step(PlayerId tp, PlayerId opp) {
  // 루리그 어택 스텝 → 가드 스텝. 어택한 뒤 업하면 다시 어택할 수 있다(WD13-024 FAQ 3)
  for (;;) {
    if (end_attack_requested_ || skipped(tp, STEP_LRIG_ATTACK)) co_return;
    auto ready = [&](CardIdx l) { return l != kNoCard && !(state.cards.get(l).flags & CF_DOWN) && can_attack(l) && attack_cost_ok(l); };
    std::vector<CardIdx> cands;
    if (const CardIdx c0 = center_lrig(tp); ready(c0)) cands.push_back(c0);
    // 「このターン、あなたはレベル１以上のアシストルリグでアタックできる」(WX25-P1-048): 센터와 같은 절차로 원하는 순서(FAQ 1)
    if (effects.seen(EFFECT_ASSIST_ATTACK) && player_affected(tp, EFFECT_ASSIST_ATTACK))
      for (ZoneId z : state.zones.zones_of(tp, ZoneKind::LrigAssist))
        if (const CardIdx l = occupant(z); l != kNoCard && level_of(l) >= 1 && ready(l)) cands.push_back(l);
    if (cands.empty()) co_return;
    Response r = co_await ask(cards_req(tp, HINT_ATTACK_LRIG, cands, 0, 1));
    if (r.picks.empty()) co_return;
    const CardIdx center = r.picks[0];  // 어택하는 루리그(어시스트일 수도 있다)
    // 「《無》《無》を支払わないかぎりアタックできない」(WXDi-P03-036): 루리그도 어택 코스트를 낸다
    if (const auto [ena, discard] = attack_cost(center); !ena.empty() || discard) {
      for (CardIdx c : co_await pay_ena(tp, ena)) move_card(c, paid_to(c), REASON_COST, tp);
      if (discard) {
        const auto hand = state.zones.get(state.zones.find(tp, ZoneKind::Hand)).cards;
        Response d = co_await ask(cards_req(tp, HINT_DISCARD, hand, discard, discard));
        for (uint32_t c : d.picks) move_card(c, state.zones.find(tp, ZoneKind::Trash), REASON_COST | REASON_DISCARD, tp);
      }
    }
    // 「…を場からトラッシュに置かないかぎりアタックできない」를 얻은 루리그(WX24-P3-049): 시그니와 같이 어택 선언에 붙어 먼저
    if (effects.seen(EFFECT_ATTACK_DECLARE))
      for (Effect* e : affecting(center, EFFECT_ATTACK_DECLARE))
        if (e->operation_ref) {
          Pending t;
          t.effect = e->id;
          t.handler = center;
          t.player = tp;
          co_await run_lua(e->operation_ref, t, false);
        }
    {
      const ObjId oid = state.cards.get(center).oid;
      set_flags(center, state.cards.get(center).flags | CF_DOWN);
      note_down(center);
      ++attacked_[oid];
      ++attacks_this_turn_;
      attacking = center;
      msg_attack(center);
      attack_negated = next_attack_negated(false);
      Event ev;
      ev.code = EVENT_ATTACK;
      ev.cards = {center};
      ev.player = tp;
      ev.reason_player = tp;
      raise(ev);
      co_await resolve();
      // 「ダメージを３回与える」: 몇 번 가드할지 첫 대미지 전에 한꺼번에 정한다(WXK01-004 FAQ 7·8)
      int32_t hits = 1;
      for (Effect* e : affecting(center, EFFECT_MULTI_DAMAGE)) hits = std::max(hits, eval_value(*e, center));
      uint32_t guarded_hits = 0;
      bool asked = false;
      for (int32_t hit = 0; hit < hits; ++hit)
      if (state.cards.get(center).oid == oid && !attack_negated) {
        if (!asked) {
          asked = true;
          // 추가로 버려야 하는 장수. 추가로 버리는 카드는 가드할 수 없는 레벨이어도 된다(WDK04-001 FAQ 1·2)
          const uint32_t extra = static_cast<uint32_t>(guard_cost(opp, GUARD_COST_ICON));
          const uint32_t per = 1 + extra;
          // 「対戦相手は追加で《無》《無》を支払わないかぎり【ガード】ができない」(EFFECT_GUARD_COST·GUARD_COST_ENA, 겹치면 더한다. WXDi-P01-035 FAQ 2)
          std::string gcost;
          for (int32_t i = guard_cost(opp, GUARD_COST_ENA); i > 0; --i) gcost += "{C}";
          std::vector<CardIdx> guards;
          bool can = false;
          const auto& hand = state.zones.get(state.zones.find(opp, ZoneKind::Hand)).cards;
          for (CardIdx c : hand) {
            if (!has_guard(c)) continue;
            const bool ok = !cannot_guard(opp, c);
            can |= ok;
            if (ok || extra) guards.push_back(c);
          }
          // 「《ガードアイコン》を持つカードを１枚捨てる代わりに手札を３枚捨ててもよい」(WXDi-P06-006): 패 전부가 후보, 가드 아이콘 아닌 카드는 3장이 가드 1번
          const bool by_three = extra == 0 && guard_cost(opp, GUARD_COST_BY_THREE) > 0;
          uint32_t usable = 0;
          for (CardIdx c : hand)
            if (has_guard(c) && !cannot_guard(opp, c)) ++usable;
          if (by_three && hand.size() >= 3) {
            can = true;
            guards.assign(hand.begin(), hand.end());
          }
          // 「…捨てる代わりにエナゾーンから＜植物＞のシグニ１枚をトラッシュに置いてもよい」(WX24-P2-026): 그 에나 카드도 가드 1번.
          // SetEnaCost가 있으면 그 카드로 가드할 때 추가로 낸다(「エナゾーンからカード１枚と《ガードアイコン》を持つカード１枚」 WX25-P2-007 = 《無》)
          std::unordered_map<CardIdx, std::string> alt_cost;
          if (extra == 0 && !by_three)
            for (Effect* e : player_effects(opp, EFFECT_GUARD_COST)) {
              if (e->label != GUARD_COST_ENA_ALT) continue;
              for (CardIdx c : state.zones.get(state.zones.find(opp, ZoneKind::Ena)).cards)
                if ((!e->target_ref || call_filter(e->target_ref, e->id, c)) && std::find(guards.begin(), guards.end(), c) == guards.end() &&
                    (e->ena_cost.empty() || can_pay(opp, e->ena_cost))) {
                  guards.push_back(c);
                  if (!e->ena_cost.empty()) alt_cost[c] = e->ena_cost;
                  can = true;
                }
            }
          // 「…捨てる代わりに手札を１枚捨ててもよい」(WX24-P4-026): 패의 아무 카드나 가드 1번. SetTarget이 있으면 그 카드만(「手札から＜天使＞のシグニを」 WX25-P1-071)
          if (extra == 0 && !by_three)
            for (Effect* e : player_effects(opp, EFFECT_GUARD_COST)) {
              if (e->label != GUARD_COST_ANY_HAND || eval_value(*e, kNoCard) <= 0) continue;
              for (CardIdx c : hand)
                if ((!e->target_ref || call_filter(e->target_ref, e->id, c)) && std::find(guards.begin(), guards.end(), c) == guards.end()) {
                  guards.push_back(c);
                  can = true;
                }
            }
          // 「《ガードアイコン》を持つカードを１枚捨てる代わりにこのシグニを場からトラッシュに置いてもよい」(WX26-P1-073)
          if (extra == 0 && !by_three && effects.seen(EFFECT_GUARD_COST))
            for (ZoneKind zk : {ZoneKind::Signi, ZoneKind::Cheer})
              for (ZoneId z : state.zones.zones_of(opp, zk)) {
                const CardIdx c = occupant(z);
                if (c == kNoCard) continue;
                bool ok = false;
                for (Effect* e : affecting(c, EFFECT_GUARD_COST))
                  if (e->label == GUARD_COST_SIGNI_ALT) ok = true;
                if (ok && std::find(guards.begin(), guards.end(), c) == guards.end()) {
                  guards.push_back(c);
                  can = true;
                }
              }
          if (!can || guards.size() < per || guard_banned(opp)) guards.clear();
          uint32_t most = std::min<uint32_t>(static_cast<uint32_t>(hits),
                                             by_three ? usable + static_cast<uint32_t>(hand.size() - usable) / 3 : static_cast<uint32_t>(guards.size()) / per);
          // 「追加で手札を１枚捨てるか《無》を支払わないかぎり」(WXDi-P05-005): 가드 한 번마다 tax번, 남은 패나 《無》로
          const uint32_t tax = static_cast<uint32_t>(guard_cost(opp, GUARD_COST_TAX));
          if (tax) {
            const uint32_t ena = static_cast<uint32_t>(state.zones.get(state.zones.find(opp, ZoneKind::Ena)).cards.size());
            while (most > 0 && static_cast<uint32_t>(hand.size()) - std::min<uint32_t>(static_cast<uint32_t>(hand.size()), most * per) + ena < most * tax) --most;
          }
          if (!gcost.empty()) {
            uint32_t k = 0;
            std::string all;
            while (k < most && can_pay(opp, all + gcost)) {
              all += gcost;
              ++k;
            }
            most = k;
          }
          if (!guards.empty() && most > 0) {
            Request gr = cards_req(opp, HINT_GUARD, guards, 0, by_three ? static_cast<uint32_t>(guards.size()) : most * per);
            gr.check = [this, opp, per, by_three, most, alt_cost](const std::vector<uint32_t>& picks, Retry& why) {
              if (picks.empty()) return true;
              std::string more;
              for (uint32_t c : picks)
                if (auto it = alt_cost.find(c); it != alt_cost.end()) more += it->second;
              if (!more.empty() && !can_pay(opp, more)) {
                why = {WX_RETRY_EXTRA_COST};
                return false;
              }
              if (by_three) {
                const auto ok = static_cast<uint32_t>(std::count_if(picks.begin(), picks.end(), [&](uint32_t c) { return has_guard(c) && !cannot_guard(opp, c); }));
                const uint32_t rest = static_cast<uint32_t>(picks.size()) - ok;
                if (rest % 3 == 0 && ok + rest / 3 <= most) return true;
                why = {WX_RETRY_GUARD_BY_THREE};
                return false;
              }
              if (picks.size() % per) {
                why = {WX_RETRY_GUARD_PER, static_cast<int32_t>(per)};
                return false;
              }
              const auto ok = std::count_if(picks.begin(), picks.end(), [&](uint32_t c) { return !cannot_guard(opp, c); });
              if (static_cast<size_t>(ok) >= picks.size() / per) return true;
              why = {WX_RETRY_GUARD_CARD};
              return false;
            };
            Response g = co_await ask(std::move(gr));
            std::string alt_more;
            for (uint32_t c : g.picks)
              if (auto it = alt_cost.find(c); it != alt_cost.end()) alt_more += it->second;
            for (uint32_t c : g.picks)
              move_card(c, state.zones.find(opp, ZoneKind::Trash), ((location_of(c) & (LOCATION_ENA | LOCATION_SZONE)) ? REASON_COST : REASON_DISCARD) | REASON_GUARD, opp);
            if (!alt_more.empty()) co_await pay_by_effect(opp, alt_more);
            if (by_three) {
              const auto ok = static_cast<uint32_t>(std::count_if(g.picks.begin(), g.picks.end(), [&](uint32_t c) { return has_guard(c) && !cannot_guard(opp, c); }));
              guarded_hits = ok + (static_cast<uint32_t>(g.picks.size()) - ok) / 3;
            } else {
              guarded_hits = static_cast<uint32_t>(g.picks.size()) / per;
            }
            // 가드 한 번마다 「手札を１枚捨てるか《無》」: 패를 고르면 버리고, 고르지 않으면 《無》
            for (uint32_t i = 0; i < guarded_hits * tax; ++i) {
              const auto& h2 = state.zones.get(state.zones.find(opp, ZoneKind::Hand)).cards;
              const bool pay = can_pay(opp, "{C}");
              if (!h2.empty()) {
                Request tr = cards_req(opp, HINT_DISCARD, h2, pay ? 0 : 1, 1);
                Response t = co_await ask(std::move(tr));
                if (!t.picks.empty()) {
                  move_card(t.picks[0], state.zones.find(opp, ZoneKind::Trash), REASON_DISCARD, opp);
                  continue;
                }
              }
              if (pay) co_await pay_by_effect(opp, "{C}");
            }
            for (uint32_t i = 0; i < guarded_hits && !gcost.empty(); ++i) co_await pay_by_effect(opp, gcost);
            for (uint32_t i = 0; i < guarded_hits; ++i) {
              Event gd;
              gd.code = EVENT_GUARDED;
              gd.player = opp;
              raise(gd);
            }
          }
          // 「《ガードアイコン》を持つカードを１枚捨てる代わりにこの能力を失ってもよい」(WX26-P1-002 リコレクト)·「…代わりに《無》を支払い
          // コラボライバー１人とコラボしてもよい」(WXDi-CP01-005, GUARD_COST_SCRIPT = SetCost): 남은 가드 횟수가 있고 가드 금지 상태가 아니며
          // 추가 가드 코스트(gcost·tax)를 낼 수 있으면 묻는다(WX26-P1-002 FAQ 2). SCRIPT는 낼 수 있는 동안 몇 번이든
          if (extra == 0 && !guard_banned(opp) && guarded_hits < static_cast<uint32_t>(hits) && effects.seen(EFFECT_GUARD_COST)) {
            std::vector<EffectId> lose_alts;
            for (Effect* e : player_effects(opp, EFFECT_GUARD_COST))
              if (e->label == GUARD_COST_LOSE_ABILITY || (e->label == GUARD_COST_SCRIPT && e->cost_ref)) lose_alts.push_back(e->id);
            for (size_t ai = 0; ai < lose_alts.size(); ++ai) {
              const EffectId eid = lose_alts[ai];
              if (guarded_hits >= static_cast<uint32_t>(hits)) break;
              Effect* e = effects.get(eid);
              if (!e) continue;
              const bool script_alt = e->label == GUARD_COST_SCRIPT;
              Pending vt;
              vt.effect = e->id;
              vt.handler = e->handler;
              vt.player = opp;
              if (script_alt && !call_trigger_check(e->cost_ref, vt, true)) continue;
              if (!gcost.empty() && !can_pay(opp, gcost)) continue;
              const uint32_t hsz = static_cast<uint32_t>(state.zones.get(state.zones.find(opp, ZoneKind::Hand)).cards.size());
              const uint32_t esz = static_cast<uint32_t>(state.zones.get(state.zones.find(opp, ZoneKind::Ena)).cards.size());
              if (tax > 0 && hsz + esz < tax) continue;
              Request r = yesno_req(opp, HINT_SCRIPT);
              r.source = e->handler;
              r.source_desc = e->desc;
              if ((co_await ask(std::move(r))).picks[0] != 1) continue;
              if (script_alt) {
                co_await run_lua(e->cost_ref, vt, true);
                --ai;  // 같은 효과로 다음 가드도 묻는다
              } else {
                delete_effect(eid);
              }
              for (uint32_t i = 0; i < tax; ++i) {
                const auto& h2 = state.zones.get(state.zones.find(opp, ZoneKind::Hand)).cards;
                const bool pay = can_pay(opp, "{C}");
                if (!h2.empty()) {
                  Request tr = cards_req(opp, HINT_DISCARD, h2, pay ? 0 : 1, 1);
                  Response t = co_await ask(std::move(tr));
                  if (!t.picks.empty()) {
                    move_card(t.picks[0], state.zones.find(opp, ZoneKind::Trash), REASON_DISCARD, opp);
                    continue;
                  }
                }
                if (pay) co_await pay_by_effect(opp, "{C}");
              }
              if (!gcost.empty()) co_await pay_by_effect(opp, gcost);
              ++guarded_hits;
              Event gd;
              gd.code = EVENT_GUARDED;
              gd.player = opp;
              raise(gd);
            }
          }
        }
        const bool guarded = static_cast<uint32_t>(hit) < guarded_hits;
        // 「対戦相手のルリグはあなたにダメージを与えない」(WX14-003)는 EFFECT_NO_DAMAGE + aux.DAMAGE.OPP_LRIG_ATTACK
        if (!guarded) {
          attack_hit_ = true;
          co_await damage(opp, crush_count(center), tp, center);
          attack_hit_ = false;
        }
        co_await resolve();
      }
      // 「そのアタックがすべて【ガード】されていた」: 무효가 된 어택은 가드한 것이 아니다(WXK11-006 FAQ 5·6)
      attack_all_guarded = guarded_hits > 0 && guarded_hits >= static_cast<uint32_t>(hits);
      // 「そのアタック終了時」
      Event fin;
      fin.code = EVENT_ATTACK_END;
      fin.cards = {center};
      fin.player = tp;
      raise(fin);
      co_await resolve();
      reset_attack();  // 「そのアタックの間」
    }
  }
}

// ── 사용(使用する) ──

std::vector<CardIdx> Duel::cards_in(PlayerId p, uint32_t self_loc, uint32_t opp_loc) {
  std::vector<CardIdx> out;
  for (ZoneId z = 0; z < state.zones.size(); ++z) {
    const Zone& zone = state.zones.get(z);
    const uint32_t mask = zone.owner == p ? self_loc : opp_loc;
    if (zone.absent || !(loc_bit(zone.kind) & mask)) continue;
    out.insert(out.end(), zone.cards.begin(), zone.cards.end());
  }
  for (ZoneId z = 0; z < state.zones.size(); ++z) {
    const Zone& zone = state.zones.get(z);
    const uint32_t mask = zone.owner == p ? self_loc : opp_loc;
    for (const auto& [l, c] : zone.layers)
      if (mask & layer_loc(l)) out.push_back(c);
  }
  // 시그니에 붙은 카드(아래 카드·【ソウル】·【アクセ】): 붙은 시그니가 있는 쪽의 범위로(WX24-P4-022 FAQ 2)
  if ((self_loc | opp_loc) & (LOCATION_UNDER | LOCATION_SOUL | LOCATION_ACCE))
    for (CardIdx c = 0; c < state.cards.size(); ++c) {
      const CardIdx host = state.cards.get(c).host;
      if (host == kNoCard || state.cards.get(host).zone == kNoZone) continue;
      const uint32_t mask = state.zones.get(state.cards.get(host).zone).owner == p ? self_loc : opp_loc;
      if (location_of(c) & mask & (LOCATION_UNDER | LOCATION_SOUL | LOCATION_ACCE)) out.push_back(c);
    }
  return out;
}

std::vector<Action> Duel::usable_actions(PlayerId p, uint32_t timing) {
  sync_grants();
  std::vector<Action> out;
  auto activate_of = [&](CardIdx c) {
    EffectId id = kNoEffect;
    const Cid text = text_of(c);
    effects.for_each([&](Effect& e) {
      if (!id && e.handler == c && (e.type & EFFECT_TYPE_ACTIVATE) && e.printed && e.text_cid == text) id = e.id;
    });
    return id;
  };
  // 스펠: 자기 턴 메인 페이즈(용어집: スペル)
  if ((timing & TIMING_MAIN) && p == turn_player)
    for (CardIdx c : state.zones.get(state.zones.find(p, ZoneKind::Hand)).cards)
      if ((type_of(c) & TYPE_SPELL) && (limit_cond_ok(c, p) || player_affected(p, EFFECT_IGNORE_LIMIT)))
        if (EffectId e = activate_of(c)) out.push_back({ActionKind::UseCard, c, kNoZone, e, p});
  // 「このターン、あなたはそれらを使用してもよい（コストは支払う）」(WX25-P1-022): 어느 쪽 트래시의 그 스펠. 옮기면 다른 카드라 한 번(FAQ 2)
  if ((timing & TIMING_MAIN) && p == turn_player && effects.seen(EFFECT_USE_FROM_TRASH))
    for (PlayerId q = 0; q < 2; ++q)
      for (CardIdx c : state.zones.get(state.zones.find(q, ZoneKind::Trash)).cards)
        if ((type_of(c) & TYPE_SPELL) && usable_from_trash(c, p) && (limit_cond_ok(c, p) || player_affected(p, EFFECT_IGNORE_LIMIT)))
          if (EffectId e = activate_of(c)) out.push_back({ActionKind::UseCard, c, kNoZone, e, p});
  // 아츠: 사용 타이밍이 맞는 것(용어집: アーツ, 使用タイミング). 피스는 루리그가 3체일 때(용어집: ピース).
  // 스펠/クラフト는 메인 페이즈에 루리그 덱에서 쓴다(WXDi-P14-TK01 「このスペルはあなたのメインフェイズにルリグデッキから使用できる」). 쓴 뒤 트래시 대신 제외는 クラフト 룰
  const bool three = lrig_count(p) == 3;
  for (CardIdx c : state.zones.get(state.zones.find(p, ZoneKind::LrigDeck)).cards) {
    const uint32_t t = type_of(c);
    const bool craft_spell = (t & TYPE_SPELL) && (t & TYPE_CRAFT);
    // 피스/クラフト는 루리그가 3체가 아니어도 쓴다(WXDi-P16-TK01 「このピースはあなたの場にルリグが３体いなくても使用できる」)
    if (!(t & TYPE_ARTS) && !((t & TYPE_PIECE) && (three || (t & TYPE_CRAFT))) && !craft_spell) continue;
    if (((craft_spell ? TIMING_MAIN : timing_of(c)) & timing) && (limit_cond_ok(c, p) || player_affected(p, EFFECT_IGNORE_LIMIT)))
      if (EffectId e = activate_of(c)) out.push_back({ActionKind::UseCard, c, kNoZone, e, p});
  }
  // 「このターン、それをあなたのルリグデッキにあるかのように使用してもよい」(PR-433): 루리그 트래시의 아츠
  if (effects.seen(EFFECT_USE_AS_LDECK))
    for (PlayerId q = 0; q < 2; ++q)
      for (CardIdx c : state.zones.get(state.zones.find(q, ZoneKind::LrigTrash)).cards)
        if ((type_of(c) & TYPE_ARTS) && usable_as_ldeck(c, p) && (timing_of(c) & timing) &&
            (limit_cond_ok(c, p) || player_affected(p, EFFECT_IGNORE_LIMIT)))
          if (EffectId e = activate_of(c)) out.push_back({ActionKind::UseCard, c, kNoZone, e, p});
  // 【起】
  std::vector<Effect*> ign;
  effects.for_each([&](Effect& e) {
    if (e.type & EFFECT_TYPE_IGNITION) ign.push_back(&e);
  });
  for (Effect* e : ign) {
    // 플레이어가 얻은 【起】(「このゲームの間、あなたは以下の能力を得る」 WX25-P2-001·003): 핸들러 없이 플레이어에 등록. 행동의 카드는 없다(프레임은 플레이어 칸)
    const bool player_ability = e->handler == kNoCard;
    if (player_ability ? e->owner_player != p : state.cards.get(e->handler).controller != p) continue;
    if (!effect_live(*e)) continue;
    if (!((e->timing ? e->timing : TIMING_MAIN) & timing)) continue;
    if ((!player_ability && !ability_active(*e)) || effect_suppressed(*e) || !count_ok(*e)) continue;
    out.push_back({ActionKind::UseAbility, e->handler, kNoZone, e->id, p});
  }
  std::erase_if(out, [&](const Action& a) { return !can_use(a); });
  // 「このキーは《アタックフェイズアイコン》を得る」(WXK08-005): 메인 페이즈 밖에서도 키를 낸다(메인 페이즈는 main_phase가 넣는다)
  if (!(timing & TIMING_MAIN) && effects.seen(EFFECT_ADD_TIMING))
    for (CardIdx c : state.zones.get(state.zones.find(p, ZoneKind::LrigDeck)).cards)
      if ((type_of(c) & TYPE_KEY) && (timing_of(c) & timing) && can_play_key(p, c))
        out.push_back({ActionKind::PlayKey, c, state.zones.find(p, ZoneKind::Key), kNoEffect, p});
  // 레조나: 출현 조건의 타이밍이 맞고 조건을 채울 수 있는 것(faq.txt 「メインフェイズ」 2)
  for (CardIdx c : state.zones.get(state.zones.find(p, ZoneKind::LrigDeck)).cards) {
    if (!(type_of(c) & TYPE_RESONA)) continue;
    for (Effect* e : affecting(c, EFFECT_RESONA))
      if ((((e->timing ? e->timing : TIMING_MAIN) | timing_of(c)) & timing) && resona_feasible(c, *e)) {
        out.push_back({ActionKind::PlayResona, c, kNoZone, e->id, p});
        break;
      }
  }
  // 어시스트 루리그 그로우: 그 카드의 사용 타이밍에, 한 턴에 몇 번이든(용어집: アシストルリグ, faq.txt 「メインフェイズ」 5)
  const auto& ldeck = state.zones.get(state.zones.find(p, ZoneKind::LrigDeck)).cards;
  for (ZoneId z : state.zones.zones_of(p, ZoneKind::LrigAssist))
    for (CardIdx c : ldeck)
      if ((type_of(c) & TYPE_ASSIST_LRIG) && (timing_of(c) & timing) && can_grow(z, c))
        out.push_back({ActionKind::Grow, c, z, kNoEffect, p});
  return out;
}

bool Duel::use_forbidden(PlayerId p, CardIdx c) {
  for (const uint32_t code : {EFFECT_CANNOT_USE_ARTS, EFFECT_CANNOT_USE}) {
    if (code == EFFECT_CANNOT_USE_ARTS && !(type_of(c) & TYPE_ARTS)) continue;
    for (Effect* e : player_effects(p, code))
      if (!e->target_ref || call_filter(e->target_ref, e->id, c)) return true;
  }
  return false;
}

bool Duel::can_use(const Action& a) {
  Effect* e = effects.get(a.effect);
  if (!e) return false;
  if (a.kind == ActionKind::UseCard && use_forbidden(a.player, a.card)) return false;
  Pending t;
  t.effect = e->id;
  t.handler = a.card;
  t.player = a.player;
  if (e->condition_ref && !call_trigger_check(e->condition_ref, t, false)) return false;
  if (e->target_ref && !call_trigger_check(e->target_ref, t, true)) return false;
  if (a.kind == ActionKind::UseAbility && a.card != kNoCard && has_keyword(a.card, EFFECT_FREE_IGNITION)) return coins_for(a.player, a.card) >= coin_cost(a);
  if (e->cost_ref && !call_trigger_check(e->cost_ref, t, true)) return false;
  if (coins_for(a.player, a.card) < coin_cost(a)) return false;
  if (!exceed_ok(a.player, *e)) return false;
  std::string cost = a.kind == ActionKind::UseCard ? use_cost(a.player, a.card) : ability_cost(a.player, *e);
  if (e->min_cost_ref) cost = call_cost(e->min_cost_ref, e->id, a.player, cost);
  if (can_pay(a.player, cost, e->id)) return true;
  return can_bet(a) && e->has_bet_cost && can_pay(a.player, e->bet_cost, e->id);
}

// ベット할 수 있는가: 아츠에 ベット가 있고 코스트 코인 + ベット 코인을 가졌다
bool Duel::can_bet(const Action& a) {
  const Effect* e = effects.get(a.effect);
  return a.kind == ActionKind::UseCard && e && e->bet && coins_for(a.player, a.card) >= coin_cost(a) + e->bet &&
         !player_affected(a.player, EFFECT_NO_ENCORE_BET);
}

std::vector<PaySource> Duel::pay_sources(PlayerId p, EffectId for_effect) {
  std::vector<PaySource> out;
  // 「１以上のエナコストを支払えない」: 0인 코스트만 낼 수 있다(SPK01-10 FAQ 1)
  if (effects.seen(EFFECT_NO_ENA_PAY) && player_affected(p, EFFECT_NO_ENA_PAY)) return out;
  // 제한: 무색 카드로는 못 낸다 / 《無》를 낼 수 있는 색
  bool colored_only = effects.seen(EFFECT_PAY_COLORED_ONLY) && player_affected(p, EFFECT_PAY_COLORED_ONLY);
  int32_t colorless_mask = -1;
  if (const Effect* fe = effects.get(for_effect)) {
    colored_only |= (fe->property & EFFECT_FLAG_PAY_COLORED) != 0;
    if (fe->pay_limit_ref) colorless_mask = call_value(fe->pay_limit_ref, fe->id, fe->handler);
  }
  auto decode = [](PaySource& s, int32_t v) {
    s.multi_colors = static_cast<uint8_t>(v & 0xff);
    s.multi_min = static_cast<uint8_t>((v >> 8) & 0xf);
    s.multi_max = static_cast<uint8_t>((v >> 12) & 0xf);
    s.multi_colorless = ((v >> 16) & 1) != 0;
  };
  auto finish = [&](PaySource& s) {
    if (colored_only && color_of(s.card) == 0) return false;
    if (colorless_mask >= 0) {
      s.colorless = (s.colors & colorless_mask) != 0;
      s.multi_colorless = s.multi_colorless && (s.multi_colors & colorless_mask) != 0;
    }
    return true;
  };
  for (CardIdx c : state.zones.get(state.zones.find(p, ZoneKind::Ena)).cards) {
    PaySource s;
    s.card = c;
    s.colors = pay_color(c);
    if (effects.seen(EFFECT_PAY_MULTI))
      for (Effect* e : affecting(c, EFFECT_PAY_MULTI)) decode(s, eval_value(*e, c));
    if (finish(s)) out.push_back(s);
  }
  // 에나 존 밖의 지불 수단(SINGLE EFFECT_PAY_MULTI)
  if (effects.seen(EFFECT_PAY_MULTI)) {
    std::vector<CardIdx> extra;
    effects.for_each([&](Effect& e) {
      if (e.code == EFFECT_PAY_MULTI && (e.type & EFFECT_TYPE_SINGLE) && e.handler != kNoCard && effect_live(e) &&
          state.cards.get(e.handler).controller == p && !(location_of(e.handler) & LOCATION_ENA) &&
          std::find(extra.begin(), extra.end(), e.handler) == extra.end())
        extra.push_back(e.handler);
    });
    for (CardIdx c : extra) {
      const auto list = affecting(c, EFFECT_PAY_MULTI);
      if (list.empty()) continue;
      PaySource s;
      s.card = c;
      s.single = false;
      decode(s, eval_value(*list.front(), c));
      if (finish(s)) out.push_back(s);
    }
  }
  // 에나 존 밖의 카드를 에나 존에 있는 것처럼(EFFECT_PAY_AS_ENA. 예: 시그니의 아래 카드, WXDi-P10-041).
  // 【マルチエナ】 등 에나 존의 색도 본다(FAQ 1). 에나 존의 카드와 이미 지불 수단인 카드는 뺀다
  if (effects.seen(EFFECT_PAY_AS_ENA)) {
    std::vector<CardIdx> seen_cards;
    for (const PaySource& s : out) seen_cards.push_back(s.card);
    for (CardIdx c = 0; c < state.cards.size(); ++c) {
      const Card& card = state.cards.get(c);
      if (card.zone == kNoZone || state.zones.get(card.zone).owner != p || (location_of(c) & LOCATION_ENA)) continue;
      if (std::find(seen_cards.begin(), seen_cards.end(), c) != seen_cards.end()) continue;
      Effect* via = pay_as_ena_via(c);
      if (!via) continue;
      bool multi_ena = false;  // 인쇄된 【マルチエナ】(에나 존에서만 걸리는 【常】)도 에나에 있는 것처럼
      effects.for_each([&](Effect& e) { multi_ena |= e.handler == c && e.printed && e.code == EFFECT_MULTI_ENA; });
      PaySource s;
      s.card = c;
      s.colors = multi_ena ? static_cast<uint8_t>(COLOR_WHITE | COLOR_RED | COLOR_BLUE | COLOR_GREEN | COLOR_BLACK) : pay_color(c);
      s.via = pay_as_ena_key(*via);
      if (finish(s)) out.push_back(s);
    }
  }
  // 어시스트 루리그 그로우 코스트의 《無×1》 대신 루리그 아래 카드 1장을 루리그 트래시에 놓는다(WX26-P2-049)
  if (paying_assist_grow_ && effects.seen(EFFECT_ASSIST_GROW_UNDER) && player_affected(p, EFFECT_ASSIST_GROW_UNDER)) {
    std::vector<CardIdx> seen_cards;
    for (const PaySource& s : out) seen_cards.push_back(s.card);
    auto add_under = [&](ZoneId z) {
      if (z == kNoZone) return;
      const auto& cards = state.zones.get(z).cards;
      if (cards.size() <= 1) return;
      for (size_t i = 0; i + 1 < cards.size(); ++i) {
        const CardIdx c = cards[i];
        if (std::find(seen_cards.begin(), seen_cards.end(), c) != seen_cards.end()) continue;
        PaySource s;
        s.card = c;
        s.colors = 0;  // 《無》 전용
        out.push_back(s);
        seen_cards.push_back(c);
      }
    };
    add_under(state.zones.find(p, ZoneKind::LrigCenter));
    for (ZoneId z : state.zones.zones_of(p, ZoneKind::LrigAssist)) add_under(z);
  }
  return out;
}

uint64_t Duel::pay_as_ena_key(const Effect& e) {
  const uint32_t oid = e.handler != kNoCard ? state.cards.get(e.handler).oid : 0;
  return (static_cast<uint64_t>(e.id) << 32) | oid;
}

uint32_t Duel::pay_as_ena_left(const Effect& e) {
  if (e.value <= 0) return UINT32_MAX;
  const auto it = pay_as_ena_used_.find(pay_as_ena_key(e));
  const uint32_t used = it == pay_as_ena_used_.end() ? 0 : it->second;
  const auto max = static_cast<uint32_t>(e.value);
  return used >= max ? 0 : max - used;
}

Effect* Duel::pay_as_ena_via(CardIdx c) {
  for (Effect* e : affecting(c, EFFECT_PAY_AS_ENA))
    if (pay_as_ena_left(*e) > 0) return e;
  return nullptr;
}

Task<bool> Duel::rearrange(PlayerId chooser, PlayerId p, bool trap) {
  for (int round = 0; round < 8; ++round) {
    std::vector<CardIdx> cards;
    std::vector<ZoneId> zones;
    for (ZoneId z : state.zones.zones_of(p, ZoneKind::Signi)) {
      if (state.zones.get(z).absent) continue;
      zones.push_back(z);
      const CardIdx c = trap ? state.zones.get(z).layer(kLayerTrap) : occupant(z);
      if (c != kNoCard) cards.push_back(c);
    }
    // 치어 존의 시그니는 시그니 존으로만 옮길 수 있다. 그 반대는 안 된다(용어집: チアゾーン 2)
    ZoneId cheer = kNoZone;
    if (!trap && std::any_of(zones.begin(), zones.end(), [&](ZoneId z) { return occupant(z) == kNoCard; }))
      for (ZoneId z : state.zones.zones_of(p, ZoneKind::Cheer))
        if (const CardIdx c = occupant(z); c != kNoCard) cards.push_back(c), cheer = z;
    if (cards.empty()) break;
    Response pick = co_await ask(cards_req(chooser, HINT_REARRANGE, cards, 0, 1));
    if (pick.picks.empty()) break;
    const CardIdx x = pick.picks[0];
    Request r;
    r.type = ReqType::SelectOption;
    r.player = chooser;
    r.hint = HINT_ZONE;
    for (ZoneId z : zones)
      if (z != state.cards.get(x).zone && (state.cards.get(x).zone != cheer || occupant(z) == kNoCard)) r.options.push_back(z);
    if (r.options.empty()) break;
    const ZoneId to = static_cast<ZoneId>((co_await ask(std::move(r))).picks[0]);
    if (trap) {
      state.swap_set(x, to);
      continue;
    }
    // 치어 존에서 온 것은 시그니 존 사이의 이동이 아니다(EVENT_SIGNI_MOVED 없음)
    std::vector<CardIdx> moved;
    if (state.cards.get(x).zone != cheer) moved.push_back(x);
    if (const CardIdx y = occupant(to); y != kNoCard) {
      state.swap_field(x, y);
      moved.push_back(y);
    } else {
      move_card(x, to, REASON_EFFECT, chooser);
    }
    for (CardIdx m : moved) {
      Event ev;
      ev.code = EVENT_SIGNI_MOVED;
      ev.cards = {m};
      ev.player = state.cards.get(m).controller;
      ev.reason = REASON_EFFECT;
      ev.reason_player = chooser;
      raise(ev);
    }
  }
  co_return true;
}

Task<bool> Duel::pay_by_effect(PlayerId p, std::string cost) {
  for (CardIdx c : co_await pay_ena(p, cost)) move_card(c, paid_to(c), REASON_COST, p);
  co_return true;
}

bool Duel::can_pay(PlayerId p, const std::string& cost, EffectId for_effect) {
  return pay_possible(parse_ena_cost(cost), pay_sources(p, for_effect));
}

ZoneId Duel::paid_to(CardIdx c) {
  // 에나 지불로 옮기는 곳은 모두 여기를 거친다: 에나처럼 낸 장수를 센다(EFFECT_PAY_AS_ENA)
  if (effects.seen(EFFECT_PAY_AS_ENA) && !(location_of(c) & LOCATION_ENA))
    if (Effect* via = pay_as_ena_via(c)) ++pay_as_ena_used_[pay_as_ena_key(*via)];
  const ZoneId cz = state.cards.get(c).zone;
  const bool under_lrig = cz != kNoZone &&
                          (state.zones.get(cz).kind == ZoneKind::LrigCenter || state.zones.get(cz).kind == ZoneKind::LrigAssist) &&
                          occupant(cz) != c;
  const bool lrig = under_lrig || (type_of(c) & (TYPE_KEY | TYPE_LRIG | TYPE_ASSIST_LRIG)) != 0;
  return state.zones.find(state.cards.get(c).owner, lrig ? ZoneKind::LrigTrash : ZoneKind::Trash);
}

// 1 선언 → 2 코스트 → 3 대상 → 4 컷인(스펠) → 5 효과 → 6 트래시(faq.txt 「スペルの使用手順」).
// 확정 전(2의 에나 선택, 3의 대상 선택)에는 상태를 바꾸지 않고, 취소하면 처음으로 돌아간다(설계: 확정 전 취소).
std::vector<Effect*> Duel::cost_reducers(PlayerId p, CardIdx c) {
  std::vector<Effect*> out;
  if (!effects.seen(EFFECT_REDUCE_COST)) return out;
  for (Effect* e : player_effects(p, EFFECT_REDUCE_COST))
    if (!e->target_ref || call_filter(e->target_ref, e->id, c)) out.push_back(e);
  return out;
}

// 【起】의 엔 코스트. 「対戦相手のルリグの【起】能力の使用コストは《無×1》増える」(PR-046, EFFECT_IGNITION_COST_UP)
// 「次に…ルリグの【起】能力の使用コストは《無》減る」(EFFECT_IGNITION_COST_DOWN): 늘어난 코스트까지 합친 뒤 뺀다
std::string Duel::ability_cost(PlayerId p, const Effect& e) {
  std::string cost = e.ena_cost + added_ability_cost(p, e);
  for (Effect* r : ignition_reducers(p, e)) cost = reduce_ena_cost(cost, r->ena_cost);
  return cost;
}

std::vector<Effect*> Duel::ignition_reducers(PlayerId p, const Effect& e) {
  std::vector<Effect*> out;
  if (!effects.seen(EFFECT_IGNITION_COST_DOWN) || e.handler == kNoCard || !(e.type & EFFECT_TYPE_IGNITION)) return out;
  for (Effect* r : player_effects(p, EFFECT_IGNITION_COST_DOWN))
    if (r->target_ref ? call_filter(r->target_ref, r->id, e.handler) : (location_of(e.handler) & (LOCATION_LRIG | LOCATION_ASSIST)) != 0)
      out.push_back(r);
  return out;
}

Task<bool> Duel::use_exceed_free(PlayerId p, CardIdx lrig, uint32_t max_exceed) {
  std::vector<Effect*> list;
  effects.for_each([&](Effect& e) {
    if ((e.type & EFFECT_TYPE_IGNITION) && e.exceed > 0 && e.exceed <= max_exceed && e.handler != kNoCard &&
        (lrig == kNoCard ? (location_of(e.handler) & (LOCATION_LRIG | LOCATION_ASSIST)) != 0 : e.handler == lrig))
      list.push_back(&e);
  });
  std::erase_if(list, [&](Effect* e) {
    return state.cards.get(e->handler).controller != p || !effect_live(*e) || !ability_active(*e) || effect_suppressed(*e) ||
           !count_ok(*e);
  });
  if (list.empty()) co_return false;
  Request r;
  r.type = ReqType::SelectOption;
  r.player = p;
  r.hint = HINT_SCRIPT;
  for (uint32_t i = 0; i < list.size(); ++i) {
    r.options.push_back(i);
    r.option_descs.push_back(desc_of(list[i]->id));
  }
  const Effect* e = list[(co_await ask(std::move(r))).picks[0]];
  free_use_ = true;
  const bool ok = co_await use(Action{ActionKind::UseAbility, e->handler, kNoZone, e->id, p});
  free_use_ = false;
  co_return ok;
}

std::string Duel::added_ability_cost(PlayerId p, const Effect& e) {
  std::string cost;
  if (e.handler != kNoCard)
    for (Effect* up : player_effects(p, EFFECT_IGNITION_COST_UP)) {
      // SetTarget이 있으면 그 카드의 【起】(「センタールリグとシグニの【起】」, WXDi-P06-031: 장 밖의 시그니도). 없으면 루리그의 【起】
      if (up->target_ref ? !call_filter(up->target_ref, up->id, e.handler) : !(location_of(e.handler) & (LOCATION_LRIG | LOCATION_ASSIST))) continue;
      // 값이 있으면 그 횟수만큼(「凍結状態のシグニ１体につき《無×1》」, WXEX2-02). 없으면 한 번
      const int32_t n = up->value_ref || up->value ? eval_value(*up, e.handler) : 1;
      for (int32_t i = 0; i < n; ++i) cost += up->ena_cost;
    }
  return cost;
}

bool Duel::fire_trigger(CardIdx c, uint32_t desc) {
  Effect* found = nullptr;
  effects.for_each([&](Effect& e) {
    if (!found && e.handler == c && e.printed && e.is_trigger() && e.desc == desc && effect_live(e)) found = &e;
  });
  if (!found) return false;
  Pending t;
  t.effect = found->id;
  t.handler = c;
  t.player = state.cards.get(c).controller;
  pending_[t.player].push_back(t);
  return true;
}

bool Duel::usable_from_trash(CardIdx c, PlayerId p) {
  for (Effect* e : affecting(c, EFFECT_USE_FROM_TRASH))
    if (static_cast<PlayerId>(eval_value(*e, c)) == p) return true;
  return false;
}

bool Duel::usable_as_ldeck(CardIdx c, PlayerId p) {
  for (Effect* e : affecting(c, EFFECT_USE_AS_LDECK))
    if (static_cast<PlayerId>(eval_value(*e, c)) == p) return true;
  return false;
}

std::string Duel::added_use_cost(PlayerId p, CardIdx c) {
  std::string cost;
  for (Effect* e : cost_reducers(p, c))
    for (int32_t n = eval_value(*e, c); n < 0; ++n) cost += e->ena_cost;
  return cost;
}

std::string Duel::use_cost(PlayerId p, CardIdx c, uint32_t mult) {
  std::string cost;
  for (uint32_t i = 0; i < mult; ++i) cost += data(text_of(c)).cost_ena;
  // 「そのコストの色を無視して支払ってもよい」: 색 기호를 《無》로
  if ((location_of(c) & LOCATION_LTRASH) && usable_as_ldeck(c, p))
    for (char& ch : cost)
      if (ch == 'W' || ch == 'R' || ch == 'U' || ch == 'G' || ch == 'B') ch = 'C';
  return modified_cost(p, c, cost);
}

// 다른 효과의 코스트 수정(감소·増える)을 cost에 적용한다. 「コストを特定の値に変更する効果」 뒤에 적용된다(WX03-005 FAQ 1)
std::string Duel::modified_cost(PlayerId p, CardIdx c, std::string cost) {
  for (Effect* e : cost_reducers(p, c))
    // 값이 음수면 「…増える」(WX09-Re05): 그만큼 붙인다
    for (int32_t n = eval_value(*e, c); n != 0; n += n > 0 ? -1 : 1) cost = n > 0 ? reduce_ena_cost(cost, e->ena_cost) : cost + e->ena_cost;
  // 「エナコスト１つを選んで代わりに《無》として支払ってもよい」: 에나에 그 색이 가장 적은 색 기호 하나를 《無》로(어느 것을 골라도 더 내기 어려워지지 않는다)
  for (Effect* e : cost_recolors(p, c)) {
    (void)e;
    static const char kLetters[] = "WRUGB";
    size_t best = std::string::npos;
    size_t best_n = SIZE_MAX;
    for (size_t i = 0; i + 2 < cost.size(); ++i) {
      if (cost[i] != '{' || cost[i + 2] != '}') continue;
      const char* l = std::strchr(kLetters, cost[i + 1]);
      if (!l || !*l) continue;
      const uint8_t bit = static_cast<uint8_t>(1u << (l - kLetters));
      size_t n = 0;
      for (CardIdx x : state.zones.get(state.zones.find(p, ZoneKind::Ena)).cards)
        if (data(state.cards.get(x).cid).color & bit) ++n;
      if (n < best_n) {
        best_n = n;
        best = i + 1;
      }
    }
    if (best != std::string::npos) cost[best] = 'C';
  }
  return cost;
}

std::vector<Effect*> Duel::cost_recolors(PlayerId p, CardIdx c) {
  std::vector<Effect*> out;
  if (!effects.seen(EFFECT_COST_RECOLOR)) return out;
  for (Effect* e : player_effects(p, EFFECT_COST_RECOLOR))
    if (!e->target_ref || call_filter(e->target_ref, e->id, c)) out.push_back(e);
  return out;
}

uint32_t Duel::coin_cost(const Action& a) {
  const Effect* e = effects.get(a.effect);
  uint32_t n = e ? coin_tech_cost(a.player, *e) : 0;
  if (a.kind == ActionKind::UseCard) n += data(text_of(a.card)).cost_coin;
  return n;
}

bool Duel::exceed_ok(PlayerId p, const Effect& e) {
  const auto cards = exceed_cards(p);
  if (cards.size() < e.exceed) return false;
  if (!e.check_ref || e.exceed == 0) return true;
  // 조합을 다 본다(아래 카드는 많지 않다)
  std::vector<CardIdx> pick;
  std::function<bool(size_t)> go = [&](size_t i) -> bool {
    if (pick.size() == e.exceed) return call_group_check(e.check_ref, pick);
    for (size_t j = i; j < cards.size(); ++j) {
      pick.push_back(cards[j]);
      if (go(j + 1)) return true;
      pick.pop_back();
    }
    return false;
  };
  return go(0);
}

Task<std::vector<CardIdx>> Duel::pick_exceed(PlayerId p, uint32_t n, bool cancelable, int check) {
  if (n == 0) co_return std::vector<CardIdx>{};
  Request r = cards_req(p, HINT_EXCEED, exceed_cards(p), n, n);
  if (check)
    r.check = [this, check](const std::vector<uint32_t>& picks, Retry& why) {
      if (call_group_check(check, std::vector<CardIdx>(picks.begin(), picks.end()))) return true;
      why = {WX_RETRY_EXCEED};
      return false;
    };
  r.cancelable = cancelable;
  Response res = co_await ask(std::move(r));
  co_return std::vector<CardIdx>(res.picks.begin(), res.picks.end());
}

Task<bool> Duel::play_key(PlayerId p, CardIdx key) {
  std::vector<CardIdx> paid;
  bool canceled = false;
  try {
    paid = co_await pay_ena(p, data(text_of(key)).cost_ena, true);
  } catch (const Canceled&) {
    canceled = true;
  }
  if (canceled) co_return false;
  for (CardIdx c : paid) move_card(c, paid_to(c), REASON_COST, p);
  if (!has_keyword(key, EFFECT_COIN_COST_ZERO)) pay_coin(p, data(text_of(key)).cost_coin);
  put_key(p, key, REASON_RULE, kNoEffect);
  co_return true;
}

size_t Duel::key_max(PlayerId p) {
  size_t n = 1;
  bool any = false;
  for (Effect* e : player_effects(p, EFFECT_MULTI_KEY)) {
    const size_t v = e->value > 0 ? static_cast<size_t>(e->value) : SIZE_MAX;
    n = any ? std::max(n, v) : v;
    any = true;
  }
  return n;
}

bool Duel::put_key(PlayerId p, CardIdx key, uint32_t reason, EffectId re) {
  // 「このキーは…の場合にしか新たに場に出すことができない」(EFFECT_CANNOT_PLAY)는 효과로 낼 때도(WDK16-05H)
  if (!(type_of(key) & TYPE_KEY) || !limit_cond_ok(key, p) || has_keyword(key, EFFECT_CANNOT_PLAY)) return false;
  const ZoneId kz = state.zones.find(p, ZoneKind::Key);
  // 키는 1장까지. 2장째를 내면 먼저 것을 루리그 트래시에(용어집: キー). 「キーを好きな枚数」면 그대로 둔다(WXK03-003A)
  // 「２枚まで」처럼 넘으면 룰 처리가 남길 것을 고르게 한다
  if (key_max(p) <= 1)
    for (CardIdx old : std::vector<CardIdx>(state.zones.get(kz).cards))
      move_card(old, state.zones.find(state.cards.get(old).owner, ZoneKind::LrigTrash), REASON_RULE, p);
  return move_card(key, kz, reason, p, Pos::Top, re);
}

// ── 레조나(용어집: レゾナ, 出現条件) ──

std::vector<CardIdx> Duel::resona_candidates(CardIdx c, Effect& e) {
  const PlayerId p = state.cards.get(c).controller;
  std::vector<CardIdx> out;
  for (CardIdx x : cards_in(p, e.target_self ? e.target_self : LOCATION_SZONE, 0))
    if (x != c && !((location_of(x) & LOCATION_SZONE) && move_blocked(x, LOCATION_TRASH, REASON_COST, p)) && (!e.target_ref || call_filter(e.target_ref, e.id, x)))
      out.push_back(x);
  return out;
}

// 출현 조건 카드가 떠난 뒤 레조나를 놓을 수 있는 시그니 존
std::vector<ZoneId> Duel::resona_zones(PlayerId p, const std::vector<CardIdx>& leaving) {
  std::vector<ZoneId> out;
  for (ZoneId z : state.zones.zones_of(p, ZoneKind::Signi)) {
    if (state.zones.get(z).absent || !front_ok(p, z)) continue;
    const CardIdx o = occupant(z);
    if (o == kNoCard || std::find(leaving.begin(), leaving.end(), o) != leaving.end()) out.push_back(z);
  }
  return out;
}

// 레벨은 루리그 레벨 이하, 낸 뒤 장의 레벨 합계가 리미트 이하(사용자 결정 2026-11-24. 출현 조건으로 떠나는 시그니는 빼고 센다)
bool Duel::resona_ok(CardIdx c, Effect& e, const std::vector<CardIdx>& mats, Retry* why,
                     const std::vector<CardIdx>* known) {
  auto fail = [&](uint16_t code) {
    if (why) *why = {code};
    return false;
  };
  const PlayerId p = state.cards.get(c).controller;
  const size_t max = static_cast<size_t>(e.value);
  const size_t min = e.label > 0 ? static_cast<size_t>(e.label) : max;
  if (mats.size() < min || mats.size() > max) return fail(WX_RETRY_RESONA_COUNT);
  const auto cand = known ? *known : resona_candidates(c, e);
  for (CardIdx m : mats)
    if (std::find(cand.begin(), cand.end(), m) == cand.end()) return fail(WX_RETRY_RESONA_CARD);
  if (e.check_ref && !call_group_check(e.check_ref, mats)) return fail(WX_RETRY_RESONA_GROUP);
  const CardIdx center = center_lrig(p);
  if (center == kNoCard || level_of(c) > level_of(center)) return fail(WX_RETRY_RESONA_LEVEL);
  if (!limit_cond_ok(c, p)) return fail(WX_RETRY_RESONA_LIMIT_COND);
  int32_t sum = limit_cost_of(c);
  for (ZoneId s : state.zones.zones_of(p, ZoneKind::Signi))
    if (CardIdx o = occupant(s); o != kNoCard && std::find(mats.begin(), mats.end(), o) == mats.end())
      sum += limit_cost_of(o);
  if (sum > total_limit(p)) return fail(WX_RETRY_RESONA_LIMIT);
  if (resona_zones(p, mats).empty()) return fail(WX_RETRY_RESONA_ZONE);
  return true;
}

bool Duel::resona_feasible(CardIdx c, Effect& e) {
  const auto cand = resona_candidates(c, e);
  const size_t max = static_cast<size_t>(std::max(0, e.value));
  const size_t min = e.label > 0 ? static_cast<size_t>(e.label) : max;
  // 후보는 많지 않으므로 조합을 다 본다
  for (size_t k = min; k <= max && k <= cand.size(); ++k) {
    std::vector<size_t> idx(k);
    for (size_t i = 0; i < k; ++i) idx[i] = i;
    for (;;) {
      std::vector<CardIdx> mats;
      for (size_t i : idx) mats.push_back(cand[i]);
      if (resona_ok(c, e, mats, nullptr, &cand)) return true;
      size_t i = k;
      while (i > 0 && idx[i - 1] == cand.size() - k + i - 1) --i;
      if (i == 0) break;
      ++idx[i - 1];
      for (size_t j = i; j < k; ++j) idx[j] = idx[j - 1] + 1;
    }
  }
  return false;
}

Task<bool> Duel::put_on_field(CardIdx c, PlayerId p, std::vector<ZoneId> zones, bool no_play, bool down, EffectId re) {
  Request r;
  r.type = ReqType::SelectOption;
  r.player = p;
  r.hint = HINT_ZONE;
  r.options.assign(zones.begin(), zones.end());
  Response res = co_await ask(std::move(r));
  const ZoneId z = static_cast<ZoneId>(res.picks[0]);
  co_await pick_rise(c, z, p, false);
  if (const std::string cost = zone_lock_cost(p, z); !cost.empty())
    for (CardIdx x : co_await pay_ena(p, cost)) move_card(x, paid_to(x), REASON_COST, p);
  no_play_trigger = no_play;
  enter_down_ = down;
  move_card(c, z, REASON_EFFECT, p, Pos::Top, re);
  enter_down_ = false;
  no_play_trigger = false;
  co_return true;
}

// WX16-027 FAQ 1: 2체를 한 존에 겹치고 그 위에 낸다. 고르는 것은 출현 조건이라 코스트가 아니다(용어집: ライズ)
Task<bool> Duel::pick_rise(CardIdx c, ZoneId z, PlayerId p, bool cancelable) {
  rise_extra_.clear();
  Effect* e = has_rise(c) ? rise_effect(c, z, p) : nullptr;
  if (!e || e->value <= 1) co_return true;
  const uint32_t need = static_cast<uint32_t>(e->value - 1);
  const EffectId eid = e->id;
  Request r = cards_req(p, HINT_SELECT, rise_candidates(c, z, p, *e), need, need);
  r.source = c;
  r.cancelable = cancelable;
  r.check = [this, c, z, p, eid](const std::vector<uint32_t>& picks, Retry& why) {
    const std::vector<CardIdx> extra(picks.begin(), picks.end());
    if (!rise_mats_ok(z, *effects.get(eid), extra)) {
      why = {WX_RETRY_RISE};
      return false;
    }
    if (!play_limit_ok(c, z, p, extra)) {
      why = {WX_RETRY_LIMIT};
      return false;
    }
    return true;
  };
  std::vector<CardIdx> picked;
  bool canceled = false;
  try {
    Response res = co_await ask(std::move(r));
    picked.assign(res.picks.begin(), res.picks.end());
  } catch (const Canceled&) {
    canceled = true;
  }
  if (canceled) co_return false;
  rise_extra_ = std::move(picked);
  co_return true;
}

// 조건만 채우고 내지 않을 수는 없다(WD09-007 FAQ 2). 출현 조건은 코스트·효과가 아니다(용어집: 出現条件)
Task<bool> Duel::play_resona(PlayerId p, CardIdx c, EffectId eid) {
  Effect& e = *effects.get(eid);
  const auto cand = resona_candidates(c, e);
  const uint32_t n = static_cast<uint32_t>(e.value);
  Request r = cards_req(p, HINT_RESONA, cand, e.label > 0 ? static_cast<uint32_t>(e.label) : n, n);
  r.source = c;
  r.cancelable = true;
  r.check = [this, c, eid](const std::vector<uint32_t>& picks, Retry& why) {
    return resona_ok(c, *effects.get(eid), std::vector<CardIdx>(picks.begin(), picks.end()), &why);
  };
  std::vector<CardIdx> mats;
  bool canceled = false;
  try {
    Response res = co_await ask(std::move(r));
    mats.assign(res.picks.begin(), res.picks.end());
  } catch (const Canceled&) {
    canceled = true;
  }
  if (canceled) co_return false;
  resona_raw_ = true;
  move_card(c, state.zones.find(p, ZoneKind::Check), REASON_RULE, p);
  resona_raw_ = false;
  int32_t levels = 0;
  for (CardIdx m : mats) levels += level_of(m);
  auto& rec = resona_mats_[c];
  rec.clear();
  for (CardIdx m : mats) rec.push_back(text_of(m));
  const bool to_ltrash = effects.get(eid) && (effects.get(eid)->property & EFFECT_FLAG_RESONA_LTRASH);
  for (CardIdx m : mats)
    move_card(m, state.zones.find(state.cards.get(m).owner, to_ltrash && (type_of(m) & TYPE_RESONA) ? ZoneKind::LrigTrash : ZoneKind::Trash),
              (location_of(m) & LOCATION_HAND ? REASON_RULE | REASON_DISCARD : REASON_RULE) | REASON_RESONA, p);
  const auto zones = resona_zones(p, {});
  ZoneId z = zones.empty() ? kNoZone : zones.front();
  if (!zones.empty()) {
    Request zr;
    zr.type = ReqType::SelectOption;
    zr.player = p;
    zr.hint = HINT_ZONE;
    zr.source = c;
    zr.min = zr.max = 1;
    for (ZoneId x : zones) zr.options.push_back(x);
    z = static_cast<ZoneId>((co_await ask(std::move(zr))).picks[0]);
  }
  play_value_ = levels;
  // 양면 레조나: 고른 면의 출현 조건으로 냈으면 그 면으로 장에 나온다(WX13-005A FAQ 「両方の面があるレゾナ」)
  if (const Cid face = effects.get(eid)->flip_to; face && z != kNoZone) flip(c, face, p);
  if (z != kNoZone) move_card(c, z, REASON_RULE, p);
  play_value_ = 0;
  co_return true;
}

Task<bool> Duel::use(Action a) {
  if (a.kind == ActionKind::Grow) co_return co_await grow(a.player, a.zone, a.card, true);
  if (a.kind == ActionKind::PlayKey) co_return co_await play_key(a.player, a.card);
  if (a.kind == ActionKind::PlayResona) co_return co_await play_resona(a.player, a.card, a.effect);
  const PlayerId p = a.player;
  const bool is_card = a.kind == ActionKind::UseCard;
  const EffectId eid = a.effect;
  Pending t;
  t.effect = eid;
  t.handler = a.card;
  t.player = p;

  chain.push_back(ActCtx{eid, p, a.card, {}, true});
  std::vector<Effect*> frees = a.kind == ActionKind::UseAbility && a.card != kNoCard ? affecting(a.card, EFFECT_FREE_IGNITION) : std::vector<Effect*>{};
  const bool free = !frees.empty();
  const EffectId free_id = free ? frees.front()->id : kNoEffect;
  std::vector<CardIdx> paid, exceed;
  bool canceled = false, encore = false;
  // 효과로 「コストを支払わずに使用する」: 왼쪽 위의 코스트만 없다(WX04-015 FAQ 5)
  const bool free_card = std::exchange(free_use_, false);
  const uint32_t mult = std::exchange(cost_mult_, 1);
  const uint32_t coins = coin_cost(a);
  try {
    // ベット: 사용할 때 코인을 더 내도 된다. 코스트·모드·대상이 달라지므로 에나보다 먼저 묻는다(용어집: ベット, WDK-F03-10 FAQ 1, WDK08-Y06).
    // ベット 코스트로만 낼 수 있으면 묻지 않고 ベット한다
    const Effect& ue = *effects.get(eid);
    std::string cost = is_card ? use_cost(p, a.card, mult) : ability_cost(p, ue);
    // 「使用コストは《黒×0》になる」: 에나·그 밖의 코스트 모두 없다(WD08-001 FAQ 3)
    if (free) cost.clear();
    // 「コストを支払わずに」: 왼쪽 위의 코스트만 없다. 늘어난 만큼은 낸다(낼 수 없으면 쓰지 못한다)
    if (free_card) {
      cost = is_card ? added_use_cost(p, a.card) : added_ability_cost(p, ue);
      if (!cost.empty() && !can_pay(p, cost, eid)) throw Canceled{};
    }
    if (!free_card && can_bet(a)) {
      const bool must = ue.has_bet_cost && !can_pay(p, cost, eid);
      uint32_t n = ue.bet;
      if (ue.bet_max > ue.bet) {
        // 몇 개 ベット할지 고른다(0 = ベット하지 않는다)
        Request r;
        r.type = ReqType::SelectOption;
        r.player = p;
        r.hint = HINT_BET;
        r.cancelable = true;
        if (!must) r.options.push_back(0);
        const uint32_t top = std::min(ue.bet_max, coins_for(p, a.card) - coins);
        for (uint32_t v = ue.bet; v <= top; ++v) r.options.push_back(v);
        n = (co_await ask(std::move(r))).picks[0];
      } else if (!must) {
        Request r = yesno_req(p, HINT_BET);
        r.cancelable = true;
        Response res = co_await ask(std::move(r));
        if (res.picks[0] != 1) n = 0;
      }
      chain.back().bet = n > 0;
      chain.back().bet_coins = n;
      if (chain.back().bet && ue.has_bet_cost) cost = ue.bet_cost;
    }
    // 사용 선언 때 모드를 고른다. 코스트보다 먼저(faq 「スペルの使用手順」 1)
    chain.back().base_cost = cost;
    if (ue.declare_ref) co_await run_lua(ue.declare_ref, t, false);
    if (chain.back().use_cost) cost = *chain.back().use_cost;
    // 선언(모드 고르기)으로 늘어난 코스트도 낼 수 없으면 쓰지 못한다(WX19-002 FAQ 1). 코스트 없이 쓰는 지불은 취소할 수 없어 멈춘다
    if (free_card && !cost.empty() && !can_pay(p, cost, eid)) throw Canceled{};
    // 에나로 내는 앙코르도 카드 코스트와 같이 낸다(WD14-010 FAQ 1)
    if (is_card && !ue.encore_cost.empty() && !player_affected(p, EFFECT_NO_ENCORE_BET) && can_pay(p, cost + ue.encore_cost, eid)) {
      Request r = yesno_req(p, HINT_ENCORE);
      r.cancelable = true;
      Response res = co_await ask(std::move(r));
      encore = res.picks[0] == 1;
      if (encore) cost += ue.encore_cost;
    }
    bool encore_fn = false;
    if (is_card && ue.encore_ref && !encore && !player_affected(p, EFFECT_NO_ENCORE_BET) && call_trigger_check(ue.encore_ref, t, true)) {
      Request r = yesno_req(p, HINT_ENCORE);
      r.cancelable = true;
      Response res = co_await ask(std::move(r));
      encore = encore_fn = res.picks[0] == 1;
    }
    chain.back().encore_fn = encore_fn;
    paid = co_await pay_ena(p, cost, !free_card, eid);
    exceed = co_await pick_exceed(p, free_card ? 0 : effects.get(eid)->exceed, !free_card, effects.get(eid)->check_ref);
    // 앙코르 코스트는 카드 코스트와 같이 낸다(WDK09-006 FAQ 2, 용어집: アンコール)
    const uint32_t bet = chain.back().bet_coins;
    if (!free_card && is_card && effects.get(eid)->encore && !player_affected(p, EFFECT_NO_ENCORE_BET) &&
        coins_for(p, a.card) >= coins + bet + effects.get(eid)->encore) {
      Request r = yesno_req(p, HINT_ENCORE);
      r.cancelable = true;
      Response res = co_await ask(std::move(r));
      encore = res.picks[0] == 1;
    }
  } catch (const Canceled&) {
    canceled = true;
  }
  if (canceled) {
    chain.pop_back();
    co_return false;
  }
  // ── 확정: 코스트를 실제로 낸다. 대상은 그 뒤에 고르고, 여기부터는 취소할 수 없다 ──
  // 코스트로 트래시에 간 카드도 대상이 될 수 있다(WD05-008 FAQ 2, WD05-018 FAQ 1). 에나를 떠났으니 에나 대상은 안 된다(WD04-007 FAQ 1)
  chain.back().cancelable = false;
  chain.back().paid = paid;
  count_use(*effects.get(eid));
  // 「次にスペルを使用する場合…打ち消されない」(WX04-008)
  if (is_card && (type_of(a.card) & TYPE_SPELL))
    for (Effect* n : player_effects(p, EFFECT_NO_NEGATE)) {
      chain.back().no_negate = true;
      delete_effect(n->id);
      break;
    }
  if (is_card && (type_of(a.card) & TYPE_ARTS)) ++players[p].arts_used_this_turn;
  if (is_card && (type_of(a.card) & TYPE_SPELL)) ++players[p].spells_used_this_turn;
  if (is_card && (type_of(a.card) & TYPE_PIECE)) ++players[p].pieces_used_this_turn;
  if (is_card) {
    players[p].used_this_turn.push_back(a.card);
    players[p].used_this_game.push_back(a.card);
  }
  if (is_card)
    for (Effect* r : cost_reducers(p, a.card))
      if (r->property & EFFECT_FLAG_NEXT_USE) delete_effect(r->id);
  // 줄일 《無》가 없는 코스트여도 「次に使用する…【起】」에 쓴 것이다(WX25-CD1-17 FAQ 1)
  if (!is_card)
    for (Effect* r : ignition_reducers(p, *effects.get(eid)))
      if (r->property & EFFECT_FLAG_NEXT_USE) delete_effect(r->id);
  // 코스트가 《無×0》인 스펠이어도 그 스펠에 쓴 것이다(WXDi-P06-066 FAQ 2)
  if (is_card)
    for (Effect* r : cost_recolors(p, a.card))
      if (r->property & EFFECT_FLAG_NEXT_USE) delete_effect(r->id);
  if (is_card) move_card(a.card, state.zones.find(p, ZoneKind::Check), REASON_RULE, p);
  for (CardIdx c : paid) move_card(c, paid_to(c), REASON_COST, p);
  for (CardIdx c : exceed)
    move_card(c, state.zones.find(state.cards.get(c).owner, ZoneKind::LrigTrash), REASON_COST | REASON_EXCEED, p);
  flush_choices();  // 확정 전 선택(모드 등)은 카드가 체크 존에 공개된 뒤에 알린다(출처 카드를 상대도 안다)
  if (!free_card) pay_coin(p, coins + chain.back().bet_coins + (encore ? effects.get(eid)->encore : 0));
  used_coin_tech(p, *effects.get(eid));
  if (free) delete_effect(free_id);  // 「次に」: 한 번
  if (!free && !free_card && effects.get(eid)->cost_ref) co_await run_lua(effects.get(eid)->cost_ref, t, true);
  // 함수로 낸 アンコール 코스트: 카드 코스트와 같이 낸다(WX14-016 FAQ 1)
  if (chain.back().encore_fn) co_await run_lua(effects.get(eid)->encore_ref, t, false);
  if (is_card) {
    Event used;
    used.code = EVENT_USE_CARD;
    used.cards = {a.card};
    used.player = p;
    used.reason_player = p;
    raise(used);
  }
  // 「…能力が発動する場合、…代わりに発動したその能力は何もしない」(WXDi-P08-044): 코스트를 낸 뒤, 대상을 고르기 전
  if (!is_card && co_await ability_vetoed(eid, a.card, p)) chain.back().negated = true;
  if (!chain.back().negated && effects.get(eid)->target_ref) co_await run_lua(effects.get(eid)->target_ref, t, true);
  // 컷인 효과까지 처리한 뒤 스펠 효과를 처리한다. 그 사이 룰 처리·트리거는 미룬다(용어집: トリガー能力 2)
  if (is_card && (type_of(a.card) & TYPE_SPELL)) co_await use_window(opponent(p), TIMING_CUTIN, HINT_CUTIN);
  // 피스에 컷인하는 카드(WXDi-P05-006). 그 카드가 있을 때만 묻는다
  if (is_card && (type_of(a.card) & TYPE_PIECE)) co_await use_window(opponent(p), TIMING_PIECE_CUTIN, HINT_CUTIN);
  if (!chain.back().negated) msg_trigger(t);
  if (!chain.back().negated && effects.get(eid)->operation_ref) co_await run_lua(effects.get(eid)->operation_ref, t, false);
  flush_deck_moves();
  if (is_card) {
    const Card& c = state.cards.get(a.card);
    if (c.zone != kNoZone && state.zones.get(c.zone).kind == ZoneKind::Check) {
      // 아츠는 루리그 트래시, 피스는 게임에서 제외(용어집: ピース), 스펠은 트래시
      // 앙코르를 냈으면 루리그 덱으로 돌아간다
      const uint32_t type = data(c.front ? c.front : c.cid).type;  // 뒤집혔어도 앞면(사용한 카드)으로(WXDi-P16-001A FAQ 2)
      const ZoneKind to = encore                ? ZoneKind::LrigDeck
                          : (type & TYPE_PIECE) ? ZoneKind::Exclude
                          : (type & TYPE_ARTS)  ? ZoneKind::LrigTrash
                                                : ZoneKind::Trash;
      move_card(a.card, state.zones.find(c.owner, to), REASON_RULE, p);
      // 「それの効果を打ち消し、それをトラッシュから手札に戻す」
      if (const EffectId by = chain.back().bounce; by != kNoEffect && (location_of(a.card) & LOCATION_TRASH))
        move_card(a.card, state.zones.find(c.owner, ZoneKind::Hand), REASON_EFFECT, opponent(p), Pos::Top, by);
      // 「それをトラッシュから…コストを支払わずに限定条件を無視して使用してもよい」(WX07-014 FAQ 1·3)
      if (const PlayerId rc = chain.back().recast; rc < 2 && (location_of(a.card) & LOCATION_TRASH)) {
        const CardIdx sp = a.card;
        chain.pop_back();
        Request q;
        q.type = ReqType::SelectOption;
        q.player = rc;
        q.hint = HINT_SCRIPT;
        q.source = sp;
        q.options = {0, 1};
        q.min = q.max = 1;
        if ((co_await ask(std::move(q))).picks[0] == 1)
          if (const EffectId re = activate_effect(sp); re != kNoEffect) {
            const bool was = free_use_;
            free_use_ = true;
            co_await use(Action{ActionKind::UseCard, sp, kNoZone, re, rc});
            free_use_ = was;
          }
        co_return true;
      }
    }
  }
  chain.pop_back();
  co_return true;
}

Task<> Duel::use_window(PlayerId p, uint32_t timing, uint32_t hint) {
  for (;;) {
    actions_ = usable_actions(p, timing);
    if (actions_.empty() && !cfg_.always_ask) break;
    actions_.push_back({ActionKind::EndPhase, kNoCard, kNoZone, kNoEffect, p});
    Request r;
    r.type = ReqType::SelectAction;
    r.player = p;
    r.hint = hint;
    for (uint32_t i = 0; i < actions_.size(); ++i) r.options.push_back(i);
    Response res = co_await ask(std::move(r));
    const Action a = actions_[res.picks[0]];
    actions_.clear();
    if (a.kind == ActionKind::EndPhase) break;
    const bool done = co_await use(a);
    if (done && timing != TIMING_CUTIN) co_await resolve();
  }
  actions_.clear();
}

// 용어집: ダメージ, ライフクロス, クラッシュ
Task<> Duel::damage(PlayerId p, uint32_t n, PlayerId by, CardIdx src) {
  // 「このシグニが対戦相手にダメージを与える場合、そのダメージは置き換えられない」(WX26-P2-058)
  const bool no_replace = src != kNoCard && effects.seen(EFFECT_NO_DAMAGE_REPLACE) && has_keyword(src, EFFECT_NO_DAMAGE_REPLACE);
  if (!no_replace) {
  // 「代わりにダメージを受けない」: 대체는 강제이고, 라이프 클로스가 없을 때의 데미지(패배)도 대체한다(용어집: ダメージ)
  if (co_await prevent_damage(p, by, src)) co_return;
  // 「このターン、次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く」(WXDi-P15-041):
  // 플레이어에 건 EFFECT_DAMAGE_SUBSTITUTE(handler 없음, label = 장수). 반드시 대신하고 한 번. 덱이 모자라면 대신하지 못하고
  // 걸린 것은 모두 그 데미지로 끝난다(FAQ 2: 모두에게 「次に」는 그 데미지)
  {
    std::vector<EffectId> mills;
    for (Effect* e : player_effects(p, EFFECT_DAMAGE_SUBSTITUTE))
      // SetTarget이 있으면 데미지를 주는 카드가 그것일 때만(「次にあなたがシグニによってダメージを受ける場合」 WX25-P1-010)
      if (e->handler == kNoCard && e->label > 0 && (!e->target_ref || (src != kNoCard && call_filter(e->target_ref, e->id, src)))) mills.push_back(e->id);
    if (!mills.empty()) {
      const ZoneId deck = state.zones.find(p, ZoneKind::MainDeck);
      const size_t n = static_cast<size_t>(effects.get(mills.front())->label);
      if (state.zones.get(deck).cards.size() >= n) {
        for (size_t i = 0; i < n; ++i) move_card(top_of(deck), state.zones.find(p, ZoneKind::Trash), REASON_EFFECT, p);
        delete_effect(mills.front());
        co_return;
      }
      for (EffectId id : mills) delete_effect(id);
    }
  }
  // 「ダメージを受ける場合、代わりに手札を１枚捨ててもよい」(WX24-P3-005)·「代わりにアシストルリグ２体をダウンしてもよい」(WX24-P3-043):
  // SetCost가 있는 EFFECT_DAMAGE_SUBSTITUTE.
  // EFFECT_FLAG_REPLACE_FORCED가 있으면 강제 대체(WX26-P1-006 ②: 패가 없어 대체 못해도 횟수 1회 차감, FAQ 2·3).
  // 없으면 낼 수 있을 때 묻고, 내면 대신한다(그 뒤 처리는 코스트 함수가 한다)
  for (Effect* e : player_effects(p, EFFECT_DAMAGE_SUBSTITUTE)) {
    if (!e->cost_ref) continue;
    // SetTarget이 있으면 데미지를 주는 카드가 그것일 때만(「シグニによってダメージを受ける場合、代わりに手札を１枚捨ててもよい」 WX25-P2-006)
    if (e->target_ref && (src == kNoCard || !call_filter(e->target_ref, e->id, src))) continue;
    Pending vt;
    vt.effect = e->id;
    vt.handler = e->handler;
    vt.player = p;
    const int cost_ref = e->cost_ref;
    const bool forced = (e->property & EFFECT_FLAG_REPLACE_FORCED) != 0;
    if (forced) {
      const bool can = call_trigger_check(cost_ref, vt, true);
      if (e->label > 0) {
        if (--e->label == 0) delete_effect(e->id);
      } else if (e->property & EFFECT_FLAG_NEXT_USE) {
        delete_effect(e->id);
      }
      if (!can) continue;
      co_await run_lua(cost_ref, vt, true);
      co_return;
    }
    if (!call_trigger_check(cost_ref, vt, true)) continue;
    Request r = yesno_req(p, HINT_SCRIPT);
    r.source = e->handler;
    r.source_desc = e->desc;
    if ((co_await ask(std::move(r))).picks[0] != 1) continue;
    co_await run_lua(cost_ref, vt, true);
    co_return;
  }
  // 「ダメージを受ける場合、代わりにこのキーを場からルリグトラッシュに置いてもよい」(PR-K085)
  // 「…アタックによってダメージを受ける場合、代わりにこのシグニを場からトラッシュに置いてもよい」(WXDi-P08-054): 장의 시그니, 값 1이면 어택 데미지만
  for (Effect* e : player_effects(p, EFFECT_DAMAGE_SUBSTITUTE)) {
    if (e->handler == kNoCard || e->cost_ref) continue;
    const bool key = location_of(e->handler) & LOCATION_KEY;
    const bool signi = (location_of(e->handler) & LOCATION_SIGNI) && (e->value != 1 || (src != kNoCard && src == attacking));
    if (!key && !signi) continue;
    Request r = yesno_req(p, HINT_SCRIPT);
    r.source = e->handler;
    r.source_desc = e->desc;
    Response res = co_await ask(std::move(r));
    if (res.picks[0] == 1) {
      move_card(e->handler, state.zones.find(state.cards.get(e->handler).owner, key ? ZoneKind::LrigTrash : ZoneKind::Trash), REASON_EFFECT, p);
      co_return;
    }
    break;
  }
  }  // !no_replace
  const ZoneId life = state.zones.find(p, ZoneKind::LifeCloth);
  if (src != kNoCard && src == attacking) attack_damaged = true;
  msg_player(WX_MSG_DAMAGE, p);
  // 「このターン、あなたはゲームに敗北しない」(WX12-002)
  // 「このターン、あなたは…からのダメージによってゲームに敗北しない」(WX25-P3-049): SetTarget이 있으면 데미지를 주는 카드가 맞을 때만
  bool safe = false;
  for (Effect* e : player_effects(p, EFFECT_CANNOT_LOSE))
    safe |= !e->target_ref || (src != kNoCard && call_filter(e->target_ref, e->id, src));
  if (state.zones.get(life).cards.empty() && !safe) throw GameEnd{opponent(p)};
  if (state.zones.get(life).cards.empty()) co_return;
  if (const uint32_t subst = co_await crush_substitute(p, src, n); subst < n) crush(p, n - subst, by, true, src);
  Event ev;
  ev.code = EVENT_DAMAGE;
  ev.player = p;
  ev.reason_player = by;
  raise(ev);
  co_return;
}

// 「このターン、あなたのライフクロスが対戦相手のシグニによってクラッシュされる場合、代わりに…してもよい」(WX24-P4-009):
// 데미지·【ランサー】의 크러시 직전에 묻는다. 【ダブルクラッシュ】도 크러시 하나라 한 번에 대신한다(FAQ 1)
// label 1이면 「ライフクロス１枚が…クラッシュされる場合」: 크러시할 n장마다 따로 대신한다. 몇 장을 대신할지 먼저 다 정하고 낸다
// (WXDi-CP01-023 FAQ 1·2). SetCost의 ev = 이미 대신하기로 한 장수(chk 0에서 「デッキが…」를 셀 때). 돌려주는 값 = 대신한 장수
Task<uint32_t> Duel::crush_substitute(PlayerId p, CardIdx src, uint32_t n) {
  if (!effects.seen(EFFECT_CRUSH_SUBSTITUTE) || cannot_crush(p, true)) co_return 0;
  uint32_t done = 0;
  std::vector<std::pair<EffectId, uint32_t>> per_card;  // label 1: (효과, 대신할 장수)
  for (Effect* e : player_effects(p, EFFECT_CRUSH_SUBSTITUTE)) {
    if (!e->cost_ref) continue;
    if (e->target_ref && (src == kNoCard || !call_filter(e->target_ref, e->id, src))) continue;
    Pending vt;
    vt.effect = e->id;
    vt.handler = e->handler;
    vt.player = p;
    if (e->label == 1) {
      uint32_t k = 0;
      while (done + k < n) {
        vt.event.value = static_cast<int32_t>(k);
        if (!call_trigger_check(e->cost_ref, vt, true)) break;
        Request r = yesno_req(p, HINT_SCRIPT);
        r.source = e->handler;
        r.source_desc = e->desc;
        if ((co_await ask(std::move(r))).picks[0] != 1) break;
        ++k;
      }
      if (k) per_card.emplace_back(e->id, k);
      done += k;
      if (done >= n) break;
      continue;
    }
    if (!call_trigger_check(e->cost_ref, vt, true)) continue;
    Request r = yesno_req(p, HINT_SCRIPT);
    r.source = e->handler;
    r.source_desc = e->desc;
    if ((co_await ask(std::move(r))).picks[0] != 1) continue;
    co_await run_lua(e->cost_ref, vt, true);
    done = n;
    break;
  }
  for (auto [eid, k] : per_card) {
    Effect* e = effects.get(eid);
    if (!e) continue;
    for (uint32_t i = 0; i < k; ++i) {
      Pending vt;
      vt.effect = eid;
      vt.handler = e->handler;
      vt.player = p;
      co_await run_lua(e->cost_ref, vt, true);
    }
  }
  co_return std::min(done, n);
}

void Duel::crush(PlayerId p, uint32_t n, PlayerId by, bool damage, CardIdx src) {
  if (cannot_crush(p, damage)) return;
  const ZoneId life = state.zones.find(p, ZoneKind::LifeCloth);
  const ZoneId check = state.zones.find(p, ZoneKind::Check);
  // 「ライフクロスは１ターンに１枚までしかクラッシュされない」(WX20-032)
  uint32_t limit = UINT32_MAX;
  for (Effect* e : player_effects(p, EFFECT_CRUSH_LIMIT)) limit = std::min(limit, static_cast<uint32_t>(std::max(0, e->value)));
  for (uint32_t i = 0; i < n; ++i) {
    if (players[p].crushed_this_turn >= limit) break;
    const CardIdx c = top_of(life);
    if (c == kNoCard) break;
    // 「代わりに対戦相手のライフクロス１枚をクラッシュする」(WX25-P3-004): 한 장마다. 상대 라이프가 없으면 바꾸지 않는다(FAQ 3·4·5)
    if (src != kNoCard && effects.seen(EFFECT_CRUSH_SWAP)) {
      Effect* sw = nullptr;
      for (Effect* e : player_effects(p, EFFECT_CRUSH_SWAP))
        if (!e->target_ref || call_filter(e->target_ref, e->id, src)) {
          sw = e;
          break;
        }
      if (sw && top_of(state.zones.find(opponent(p), ZoneKind::LifeCloth)) != kNoCard) {
        delete_effect(sw->id);
        crush(opponent(p), 1, p, false, kNoCard);
        continue;
      }
    }
    // 「次にアタックによって…一番上のカードがクラッシュされる場合、チェックゾーンに置かれる代わりにトラッシュ」(WX25-P3-032): 라이프 버스트 없음. 【ランサー】는 아니다(FAQ 3)
    bool to_trash = false;
    if (damage && !lancer_crush_ && src != kNoCard && src == attacking && effects.seen(EFFECT_CRUSH_TO_TRASH))
      if (Effect* e = player_effect(p, EFFECT_CRUSH_TO_TRASH)) {
        if (e->property & EFFECT_FLAG_NEXT_USE) delete_effect(e->id);
        to_trash = true;
      }
    crushing_by_effect_ = (!damage && !lancer_crush_);
    move_card(c, to_trash ? state.zones.find(p, ZoneKind::Trash) : check, REASON_DAMAGE, by);
    crushing_by_effect_ = false;
    if (!to_trash) {
      crushed_.push_back(c);
      Card& cc = state.cards.get(c);
      cc.check_turn = static_cast<uint32_t>(turn_count) + 1;
      cc.check_order = ++players[p].checked_this_turn;
    }
    // 「ライフバーストは発動しない」(EFFECT_NO_BURST): 크러시하는 카드에 걸면 그 카드가 크러시한 것(WX16-067, EFFECT_FLAG_NEXT_USE면 어택 크러시 맨 위 1장만 WX26-P1-083 FAQ 1),
    // 라이프 클로스의 주인에 걸면 그 플레이어의 것(「次にクラッシュされる…」 WXEX1-72는 EFFECT_FLAG_NEXT_USE로 한 장)
    if (effects.seen(EFFECT_NO_BURST)) {
      bool no = false;
      if (src != kNoCard)
        for (Effect* e : affecting(src, EFFECT_NO_BURST)) {
          if (player_form(*e)) continue;
          if (e->property & EFFECT_FLAG_NEXT_USE) {
            if (!damage || lancer_crush_ || src != attacking) continue;
            no = true;
            delete_effect(e->id);
            break;
          }
          no = true;
        }
      if (!no)
        for (Effect* e : player_effects(p, EFFECT_NO_BURST)) {
          if (!player_form(*e) || e->target_ref) continue;  // SetTarget이 있는 것은 발동할 때 본다
          no = true;
          if (e->property & EFFECT_FLAG_NEXT_USE) delete_effect(e->id);
          break;
        }
      if (no) no_burst_.push_back(c);
    }
    ++players[p].crushed_this_turn;
    if (src != kNoCard)
      players[p].crush_log.push_back({src, state.cards.get(src).controller, type_of(src), color_of(src), classes_of(src),
                                      effects.seen(EFFECT_ALL_CLASS) && has_keyword(src, EFFECT_ALL_CLASS)});
    Event ev;
    ev.code = EVENT_CRUSHED;
    ev.cards = {c};
    ev.player = p;
    ev.reason_player = by;
    ev.source = crusher = src;
    if (lancer_crush_) ev.reason = REASON_LANCER;
    else if (damage && attack_hit_) ev.reason = REASON_ATTACK;
    raise(ev);
    crusher = kNoCard;
  }
}

// 용어집: エンドフェイズ ①②③
Task<> Duel::end_phase() {
  enter_phase(PHASE_END);
  Event ev;
  ev.code = EVENT_TURN_END;
  ev.player = turn_player;
  raise(ev);
  co_await resolve();

  const ZoneId hand = state.zones.find(turn_player, ZoneKind::Hand);
  const auto cards = state.zones.get(hand).cards;
  // 손패 상한(기본 6, WDK09-009 FAQ 1)
  const size_t limit = static_cast<size_t>(std::max(0, hand_limit(turn_player)));
  if (cards.size() > limit) {
    const uint32_t n = static_cast<uint32_t>(cards.size() - limit);
    Response r = co_await ask(cards_req(turn_player, HINT_DISCARD, cards, n, n));
    for (uint32_t c : r.picks)
      move_card(c, state.zones.find(turn_player, ZoneKind::Trash), REASON_DISCARD | REASON_RULE, turn_player);
    co_await resolve();
  }
  beat_to_trash();
  co_await resolve();
  // 「ターン終了時まで」の覚醒状態
  for (CardIdx c = 0; c < state.cards.size(); ++c)
    if (state.cards.get(c).flags & CF_AWAKE_EOT) set_flags(c, state.cards.get(c).flags & ~(CF_AWAKE | CF_AWAKE_EOT));
  reset_phase(PHASE_END);
  co_await resolve();
}

// 용어집: ビート 「手札が７枚以上の場合に６枚になるように捨てるのと同じタイミングですべてトラッシュに置かれます」
// 효과로 체크 존에 둔 카드도 같은 때 트래시로(「チェックゾーンにあるカードはターン終了時にトラッシュに置かれる」 WXDi-P11-006 FAQ 1)
void Duel::beat_to_trash() {
  for (PlayerId p = 0; p < 2; ++p)
    for (ZoneKind k : {ZoneKind::Beat, ZoneKind::Check}) {
      const ZoneId z = state.zones.find(p, k);
      for (CardIdx c : std::vector<CardIdx>(state.zones.get(z).cards))
        move_card(c, state.zones.find(state.cards.get(c).owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
    }
}

// 용어집: ターンを終了する 1~5
// 2에서 버리는 건 그때 이미 트리거해 있던 능력뿐이다. 3·5에서 새로 트리거한 능력은 처리한다(사용자 결정).
Task<> Duel::forced_turn_end() {
  enter_phase(PHASE_END);
  for (PlayerId p = 0; p < 2; ++p) {
    const ZoneId check = state.zones.find(p, ZoneKind::Check);
    for (CardIdx c : std::vector<CardIdx>(state.zones.get(check).cards))
      move_card(c, state.zones.find(state.cards.get(c).owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
  }
  crushed_.clear();
  pending_[0].clear();
  pending_[1].clear();
  end_turn_requested_ = false;
  try {
    co_await resolve();

    const ZoneId hand = state.zones.find(turn_player, ZoneKind::Hand);
    const auto cards = state.zones.get(hand).cards;
    const size_t limit = static_cast<size_t>(std::max(0, hand_limit(turn_player)));
    if (cards.size() > limit) {
      const uint32_t n = static_cast<uint32_t>(cards.size() - limit);
      Response r = co_await ask(cards_req(turn_player, HINT_DISCARD, cards, n, n));
      for (uint32_t c : r.picks)
        move_card(c, state.zones.find(turn_player, ZoneKind::Trash), REASON_DISCARD | REASON_RULE, turn_player);
      co_await resolve();
    }
    beat_to_trash();
    co_await resolve();
  } catch (const TurnEnd&) {
    // 이미 턴을 끝내는 중이다
  }
  reset_phase(PHASE_END);
  try {
    co_await resolve();
  } catch (const TurnEnd&) {
  }
  end_turn_requested_ = false;
}

// ── 룰 처리 → 트리거 ──
// 효과 하나를 처리할 때마다 룰 처리를 먼저 하고, 턴 플레이어 트리거부터 고른다.
// 새로 트리거한 것도 포함해 매번 턴 플레이어 쪽이 먼저다(faq.txt 「トリガー能力」).

Task<> Duel::resolve() {
  for (;;) {
    while (co_await rule_processing()) {
    }
    if (end_turn_requested_) {
      end_turn_requested_ = false;
      throw TurnEnd{};
    }
    PlayerId p = kNoPlayer;
    if (!pending_[turn_player].empty())
      p = turn_player;
    else if (!pending_[opponent(turn_player)].empty())
      p = opponent(turn_player);
    if (p == kNoPlayer) co_return;

    auto& q = pending_[p];
    size_t idx = 0;
    if (q.size() > 1) {  // 동시 트리거 순서는 매번 묻는다
      Request r;
      r.type = ReqType::SelectOption;
      r.player = p;
      r.hint = HINT_TRIGGER_ORDER;
      for (uint32_t i = 0; i < q.size(); ++i) {
        r.options.push_back(i);
        r.option_cards.push_back(q[i].handler);
        r.option_descs.push_back(desc_of(q[i].effect));
      }
      Response res = co_await ask(std::move(r));
      idx = res.picks[0];
    }
    Pending t = std::move(q[idx]);
    q.erase(q.begin() + static_cast<std::ptrdiff_t>(idx));
    co_await resolve_trigger(std::move(t));
  }
}

uint32_t Duel::desc_of(EffectId id) {
  Effect* e = effects.get(id);
  if (!e) return 0;
  if (e->desc) return e->desc;
  if ((e->type & EFFECT_TYPE_LIFEBURST) && e->handler != kNoCard) return lb_desc(e->handler);
  return e->made_desc;
}

// 「対戦相手のシグニの【自】【出】【起】能力が発動する場合、このシグニの下からカード２枚をトラッシュに置いてもよい。そうした場合、代わりに発動したその能力は何もしない」(WXDi-P08-044).
// 코스트를 낸 뒤 묻는다(FAQ 1). 《ターン１回》는 쓴 것으로 센다(FAQ 2). 장 밖의 시그니 능력도(FAQ 6). 【ランサー】 같은 아이콘 없는 능력은 아니다(FAQ 7)
Task<bool> Duel::ability_vetoed(EffectId eid, CardIdx handler, PlayerId p) {
  if (!effects.seen(EFFECT_ABILITY_VETO) || handler == kNoCard || !(type_of(handler) & TYPE_SIGNI)) co_return false;
  const Effect* src = effects.get(eid);
  if (!src || !(ability_type_of(*src) & (ABILITY_AUTO | ABILITY_ON_PLAY | ABILITY_IGNITION))) co_return false;
  std::vector<EffectId> vetoes;
  effects.for_each([&](Effect& v) {
    // 장의 시그니, 또는 label 1이면 루리그(「対戦相手が《無》を支払わないかぎり、その能力は何もしない」, SPDi43-01)
    if (v.code == EFFECT_ABILITY_VETO && v.handler != kNoCard &&
        (location_of(v.handler) & (v.label == 1 ? (LOCATION_SIGNI | LOCATION_LRIG) : LOCATION_SIGNI)) &&
        state.cards.get(v.handler).controller != p && effect_live(v))
      vetoes.push_back(v.id);
  });
  for (EffectId id : vetoes) {
    Effect* v = effects.get(id);
    if (!v) continue;
    Pending vt;
    vt.effect = id;
    vt.handler = v->handler;
    vt.player = state.cards.get(v->handler).controller;
    if (v->label == 1) {
      // 【自】만. 그 능력의 플레이어가 ena_cost를 내면 그대로, 안 내면(못 내면) 아무것도 하지 않는다. 발동은 한 것(FAQ 1)
      if (!(ability_type_of(*src) & ABILITY_AUTO)) continue;
      if (can_pay(p, v->ena_cost)) {
        Request r = yesno_req(p, HINT_SCRIPT);
        r.source = v->handler;
        r.source_desc = v->desc;
        if ((co_await ask(std::move(r))).picks[0] == 1) {
          for (CardIdx c : co_await pay_ena(p, v->ena_cost, false)) move_card(c, paid_to(c), REASON_COST, p);
          continue;
        }
      }
      co_return true;
    }
    if (v->cost_ref && !call_trigger_check(v->cost_ref, vt, true)) continue;
    Request r = yesno_req(vt.player, HINT_SCRIPT);
    r.source = v->handler;
    r.source_desc = v->desc;
    if ((co_await ask(std::move(r))).picks[0] != 1) continue;
    if (v->cost_ref) co_await run_lua(v->cost_ref, vt, true);
    co_return true;
  }
  co_return false;
}

Task<> Duel::resolve_trigger(Pending t) {
  if (t.builtin == Builtin::TrapOpen) {
    // 「このトラップと同じシグニゾーンにシグニがない場合、このトラップを表向きにしてもよい」(용어집: トリガー能力). 처리할 때 본다
    const Card& c = state.cards.get(t.handler);
    if (!state.is_set(t.handler) || c.oid != t.trap_oid || occupant(c.zone) != kNoCard) co_return;
    Request r = yesno_req(t.player, HINT_TRAP);
    r.source = t.handler;
    r.source_desc = desc_of(trap_ability(t.handler));
    Response res = co_await ask(std::move(r));
    if (res.picks[0] == 1) open_trap(t.handler);
    co_return;
  }
  if (t.builtin != Builtin::None) msg_trigger(t);
  if (t.builtin == Builtin::LancerCrush) {
    if (co_await crush_substitute(opponent(t.player), t.handler, 1)) co_return;
    lancer_crush_ = true;
    crush(opponent(t.player), 1, t.player, false, t.handler);
    lancer_crush_ = false;
    co_return;
  }
  if (t.builtin == Builtin::SLancer) {
    // 라이프 클로스가 있으면 크러시(데미지가 아니다), 없으면 데미지(용어집: Sランサー)
    const PlayerId opp = opponent(t.player);
    if (state.zones.get(state.zones.find(opp, ZoneKind::LifeCloth)).cards.empty())
      co_await damage(opp, 1, t.player, t.handler);
    else if (!co_await crush_substitute(opp, t.handler, 1)) {
      lancer_crush_ = true;
      crush(opp, 1, t.player, false, t.handler);
      lancer_crush_ = false;
    }
    co_return;
  }
  if (Effect* e = effects.get(t.effect)) {
    // 쓸 수 있는가(chk==0). 못 쓰면 묻지 않고 넘어간다
    bool use = count_ok(*e) && (!e->target_ref || call_trigger_check(e->target_ref, t, true));
    // 코스트가 있으면 낼 수 있을 때만, 내지 않고 발동하지 않을 수도 있다(WXDi-D01-010, WXDi-D01-015 FAQ 1)
    const bool has_cost = !e->ena_cost.empty() || e->cost_ref || e->coin_cost || e->exceed;
    const bool on_play = ability_type_of(*e) == ABILITY_ON_PLAY;
    std::string ena = e->ena_cost;
    Effect* down = nullptr;
    if (on_play && effects.seen(EFFECT_ON_PLAY_COST_DOWN))
      for (Effect* d : player_effects(t.player, EFFECT_ON_PLAY_COST_DOWN)) {
        down = d;
        ena = reduce_ena_cost(ena, d->ena_cost);
        break;
      }
    if (use && has_cost)
      use = can_pay(t.player, ena, e->id) &&
            coins_for(t.player, t.handler) >= coin_tech_cost(t.player, *e) && exceed_ok(t.player, *e) &&
            (!e->cost_ref || call_trigger_check(e->cost_ref, t, true));
    if (use && (has_cost || (e->type & EFFECT_TYPE_TRIGGER_O))) {
      Request yn = yesno_req(t.player, HINT_USE_TRIGGER);
      yn.source = t.handler;
      yn.source_desc = desc_of(t.effect);
      Response r = co_await ask(std::move(yn));
      use = r.picks[0] == 1;
    }
    // 라이프 버스트에 걸린 「…を支払わないかぎり発動しない」: 주인이 내야 발동한다(WXDi-P12-047)
    if (use && t.burst_card != kNoCard)
      if (auto tax = burst_tax_.find(t.burst_card); tax != burst_tax_.end()) {
        const std::string cost = tax->second;
        burst_tax_.erase(tax);
        use = false;
        if (can_pay(t.player, cost)) {
          Request q = yesno_req(t.player, HINT_SCRIPT);
          q.source = t.burst_card;
          if ((co_await ask(std::move(q))).picks[0] == 1) {
            co_await pay_by_effect(t.player, cost);
            use = true;
          }
        }
      }
    if (use) {
      // 「…能力が発動したとき」(WX19-066 「【自】の【英知】能力」 등): re로 그 능력을 본다
      {
        Event fired;
        fired.code = EVENT_ABILITY_FIRED;
        fired.cards = {t.handler};
        fired.player = t.player;
        fired.reason_effect = t.effect;
        raise(fired);
      }
      if (down) delete_effect(down->id);  // 「次に」: 코스트가 줄었는지와 상관없이 한 번(WXK04-075 FAQ 2)
      // 「【出】能力が発動したとき」(WXEX1-77)
      if (on_play) {
        Event fired;
        fired.code = EVENT_ON_PLAY_FIRED;
        fired.cards = {t.handler};
        fired.player = t.player;
        raise(fired);
      }
      if (t.trap_card != kNoCard || t.trap_icon) {
        Event tr;
        tr.code = EVENT_TRAP;
        tr.cards = {t.trap_card != kNoCard ? t.trap_card : t.handler};
        tr.player = t.player;
        raise(tr);
      }
      msg_trigger(t);  // 발동하기로 한 뒤에 알린다(안 쓰기로 한 능력을 상대가 알지 못하게)
      count_use(*e);
      chain.push_back(ActCtx{t.effect, t.player, t.handler, {}, false});
      chain.back().event_source = t.event.source;
      if (has_cost) {
        const auto paid = co_await pay_ena(t.player, ena, false, e->id);
        for (CardIdx c : paid) move_card(c, paid_to(c), REASON_COST, t.player);
        chain.back().paid = paid;  // Duel.GetPaidEna()(「このコストでトラッシュに置いたカード」, SPDi01-24)
        for (CardIdx c : co_await pick_exceed(t.player, e->exceed, false, e->check_ref))
          move_card(c, state.zones.find(state.cards.get(c).owner, ZoneKind::LrigTrash), REASON_COST | REASON_EXCEED, t.player);
        pay_coin(t.player, coin_tech_cost(t.player, *e));
        used_coin_tech(t.player, *e);
        if (e->cost_ref) co_await run_lua(e->cost_ref, t, true);
      }
      if (!(co_await ability_vetoed(t.effect, t.handler, t.player))) co_await run_lua(0, t, false);
      flush_deck_moves();
      chain.pop_back();
    }
  }
  if (t.trap_card != kNoCard && state.is_set(t.trap_card) && state.cards.get(t.trap_card).face_up)
    move_card(t.trap_card, state.zones.find(state.cards.get(t.trap_card).owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
  // 체크 존에서 발동한 《トラップアイコン》: 그 뒤 트래시로(WX19-025)
  if (t.trap_icon && t.handler != kNoCard && state.cards.get(t.handler).zone != kNoZone &&
      state.zones.get(state.cards.get(t.handler).zone).kind == ZoneKind::Check)
    move_card(t.handler, state.zones.find(state.cards.get(t.handler).owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
  // 라이프 버스트가 끝난 카드는 에나 존으로(용어집: ライフバースト). 두 번 발동하면 다 끝난 뒤에
  const bool more = std::any_of(pending_[t.player].begin(), pending_[t.player].end(),
                                [&](const Pending& q) { return q.burst_card != kNoCard && q.burst_card == t.burst_card; });
  if (t.burst_card != kNoCard && !more) {
    const Card& c = state.cards.get(t.burst_card);
    if (c.zone != kNoZone && state.zones.get(c.zone).kind == ZoneKind::Check) crushed_to_ena(t.burst_card);
  }
}

}  // namespace wx
