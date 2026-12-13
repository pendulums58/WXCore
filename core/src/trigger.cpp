// 카드 이동과 이벤트, 트리거 수집.
// 트리거는 사건이 일어난 순간에 모아 두고, 룰 처리 뒤에 순서대로 발동한다(용어집: トリガー能力 2·3).
#include <algorithm>
#include <bit>

#include "duel.h"

namespace wx {

// 지금 이 카드가 가진 SINGLE 트리거 능력. 이동 전에 불러 두면 LKI가 된다.
std::vector<EffectId> Duel::active_single_triggers(CardIdx c) {
  std::vector<Effect*> cand;
  effects.for_each([&](Effect& e) {
    if (e.handler == c && (e.type & (EFFECT_TYPE_SINGLE | EFFECT_TYPE_FIELD)) && e.is_trigger()) cand.push_back(&e);
  });
  std::vector<EffectId> out;
  for (Effect* e : cand) {
    if (!effect_live(*e)) continue;
    if (e->range && !(location_of(c) & e->range)) continue;
    if (e->is_ability()) {
      if (e->printed) {
        auto [text, copy] = text_source(c);
        if (e->text_cid != text || e->copy_of != copy) continue;
      }
      auto list = abilities_of(c);
      if (std::find(list.begin(), list.end(), e->id) == list.end() || ability_disabled(*e)) continue;
    }
    if (effect_suppressed(*e)) continue;
    out.push_back(e->id);
  }
  return out;
}

void Duel::push_pending(Effect& e, CardIdx handler, const Event& ev, PlayerId player) {
  Pending t;
  t.effect = e.id;
  t.handler = handler;
  t.player = player != kNoPlayer ? player : handler != kNoCard ? state.cards.get(handler).controller : e.owner_player;
  t.event = ev;
  if (e.condition_ref && !call_trigger_check(e.condition_ref, t, false)) return;
  pending_[t.player].push_back(std::move(t));
}

void Duel::collect(const Event& ev, const std::vector<EffectId>* pre_single) {
  struct Scope {
    bool& flag;
    bool old;
    ~Scope() { flag = old; }
  } scope{collecting, collecting};
  collecting = true;
  sync_grants();
  // 사건의 대상 카드 자신의 능력. 옮겨진 카드는 옮기기 직전의 능력으로(LKI). FIELD도 그 카드의 것은 여기서
  // (자기 자신이 장에서 패로 돌아갔을 때도 「シグニが場から手札に戻ったとき」가 트리거한다. WDK-F03-11 FAQ 2)
  std::vector<EffectId> done;
  for (CardIdx c : ev.cards) {
    std::vector<EffectId> list = pre_single ? *pre_single : active_single_triggers(c);
    // 「それの【出】能力は発動しない」
    const bool no_play = ev.code == EVENT_ON_PLAY && no_play_trigger;
    for (EffectId id : list) {
      Effect& e = *effects.get(id);
      if (e.code != ev.code || (no_play && (ability_type_of(e) & ABILITY_ON_PLAY))) continue;
      // 장을 떠난 카드 자신의 능력은 직전까지 장에 내고 있던 플레이어가 발동한다(WXEX2-23 FAQ 5)
      const Card& cc = state.cards.get(c);
      const bool left = !(location_of(c) & LOCATION_FIELD) && cc.prev_zone != kNoZone &&
                        state.zones.has_group(cc.prev_zone, ZG_FIELD);
      push_pending(e, (e.type & EFFECT_TYPE_FIELD) ? e.handler : c, ev,
                   left ? state.zones.get(cc.prev_zone).owner : kNoPlayer);
      done.push_back(id);
    }
  }
  // FIELD: 다른 카드·플레이어가 지켜보는 능력
  std::vector<Effect*> cand;
  effects.for_each([&](Effect& e) {
    if ((e.type & EFFECT_TYPE_FIELD) && e.is_trigger() && e.code == ev.code) cand.push_back(&e);
  });
  for (Effect* e : cand) {
    if (!effect_live(*e) || std::find(done.begin(), done.end(), e->id) != done.end()) continue;
    if (e->handler != kNoCard) {
      if (e->is_ability() ? !ability_active(*e) : (e->range && !(location_of(e->handler) & e->range)))
        continue;
    }
    if (effect_suppressed(*e)) continue;
    push_pending(*e, e->handler, ev);
  }
}

void Duel::raise(const Event& ev) { collect(ev, nullptr); }

bool Duel::move_card(CardIdx c, ZoneId to, uint32_t reason, PlayerId rp, Pos pos, EffectId re) {
  Card& card = state.cards.get(c);
  const ZoneId from = card.zone;
  // 「自分のターンの間、グロウフェイズとドローフェイズ以外でカードを引いたり手札に加えることができない」(WX05-022)
  if (state.zones.get(to).kind == ZoneKind::Hand && state.zones.get(to).owner == turn_player && phase != PHASE_DRAW &&
      phase != PHASE_GROW && from != kNoZone && state.zones.get(from).kind != ZoneKind::Hand &&
      player_affected(turn_player, EFFECT_NO_HAND_ADD))
    return false;
  // 「…に置かれる / 場を離れる場合、代わりに…」(EFFECT_MOVE_REDIRECT). 바니시면 그 바니시를 한 카드를 Duel.GetBanisher()로 본다
  // (「このシグニによってバニッシュされる場合」). 맞는 것을 하나 적용하고, 남은 것은 바뀐 곳에 대해 다시 본다.
  // 겹치면 choose_redirect로 고른 것부터, 아니면 redirects_of 순서로(WXDi-P13-045 FAQ 2: 먼저 손으로 가면 「エナゾーンに置かれる代わりに」는 실질 없음)
  if (from != kNoZone && effects.seen(EFFECT_MOVE_REDIRECT)) {
    const uint32_t from_loc = location_of(c);
    uint32_t to_loc = loc_bit(state.zones.get(to).kind);
    const Pos pos0 = pos;
    EffectId first = kNoEffect;
    if (auto it = redirect_first_.find(c); it != redirect_first_.end()) {
      first = it->second;
      redirect_first_.erase(it);
    }
    const std::vector<Effect*> list = redirects_of(c);
    std::vector<EffectId> used;
    for (;;) {
      Effect* hit = nullptr;
      uint32_t nloc = 0;
      bool nbottom = false;
      auto fits = [&](Effect* e) {
        if (!e->value_ref || std::find(used.begin(), used.end(), e->id) != used.end()) return false;
        const auto [loc, bottom] = call_redirect(e->value_ref, e->id, c, from_loc, to_loc, reason, rp);
        if (!loc || loc == to_loc || std::popcount(loc) != 1) return false;
        hit = e, nloc = loc, nbottom = bottom;
        return true;
      };
      for (Effect* e : list)
        if (e->id == first && fits(e)) break;
      first = kNoEffect;
      if (!hit)
        for (Effect* e : list)
          if (fits(e)) break;
      if (!hit) break;
      used.push_back(hit->id);
      // 「次に…場合、代わりに」(WX24-P4-050): 한 번 쓰면 사라진다
      if (hit->property & EFFECT_FLAG_NEXT_USE) delete_effect(hit->id);
      to = state.zones.find(card.owner, static_cast<ZoneKind>(std::countr_zero(nloc)));
      to_loc = nloc;
      pos = nbottom ? Pos::Bottom : pos0;
    }
  }
  // 「…に移動しない」「場から手札に戻らない」「自分で…トラッシュに置くことができない」(EFFECT_NO_MOVE, aux.NOMOVE)
  if (from != kNoZone)
    if (Effect* b = move_blocked(c, loc_bit(state.zones.get(to).kind), reason, rp)) {
      if (b->property & EFFECT_FLAG_NEXT_USE) delete_effect(b->id);
      return false;
    }
  if ((reason & REASON_EFFECT) && card.host == kNoCard) {
    if (const Effect* src = effects.get(re); src && immune(c, *src)) return false;
    note_arts_hit(c, re);
  }
  // 레조나가 루리그 덱·루리그 트래시·시그니 존·치어 존 밖으로 가려 하면 그곳에 놓이지 않고 대신 루리그 덱으로
  // (용어집: レゾナ 2·3, WXK11-013 FAQ 3 「実際にトラッシュには置かれていません」). 룰이라 능력을 잃어도 적용(WX07-008 FAQ 5).
  // 레조나가 아닌 상태면 그곳에 갔다가 룰 처리로 돌아간다(용어집: レゾナ 6, WX21-027 FAQ 4)
  if (!resona_raw_ && (data(card.cid).type & TYPE_RESONA) && (type_of(c) & TYPE_RESONA)) {
    const ZoneKind k = state.zones.get(to).kind;
    if (k != ZoneKind::LrigDeck && k != ZoneKind::LrigTrash && k != ZoneKind::Signi && k != ZoneKind::Cheer) {
      // 「バニッシュされる場合、ルリグデッキに戻る代わりにルリグトラッシュ」(WX10-008)
      to = state.zones.find(card.owner, ZoneKind::LrigDeck);
      pos = Pos::Top;
    }
  }
  const uint32_t layer = state.layer_of(c);
  const bool set = layer != State::kNoLayer;
  const bool leftover = state.is_leftover(c) || set;  // 【トラップ】, 붙어 있던·아래 카드는 장의 시그니가 아니다
  const bool from_field = from != kNoZone && card.host == kNoCard && !leftover && state.zones.has_group(from, ZG_FIELD);
  if (from_field) card.prev_acce = state.has_acce(c);
  if (from_field) card.prev_infected = infected(c);
  if (from_field) {
    card.prev_cross = is_cross(c);
    card.prev_charmed = state.charm_of(c) != kNoCard;
    if (type_of(c) & TYPE_SIGNI) card.prev_power = power_of(c);
  }
  card.prev_charm = card.charm && card.host != kNoCard;
  card.prev_acce_card = card.acce && card.host != kNoCard;
  // 傀儡状態(주인이 아닌 플레이어의 장)의 시그니가 장을 떠나면 대신 주인의 트래시로(WDK17-007 주석, WDK17-012 FAQ)
  if (from_field && !state.zones.has_group(to, ZG_FIELD) && card.controller != card.owner) {
    to = state.zones.find(card.owner, ZoneKind::Trash);
    pos = Pos::Top;
  }
  // クラフト: 루리그 덱·체크 존 밖에 놓이는 경우 대신 게임에서 제외(WXK01-TK-01A, 용어집: クラフト).
  // 레조나인 クラフト는 장에 나오고, 장을 떠나면 루리그 덱 대신 제외(WXDi-P11-TK01 「場を離れるとゲームから除外される」)
  if (data(card.cid).type & TYPE_CRAFT) {
    const ZoneKind k = state.zones.get(to).kind;
    const bool to_field = state.zones.has_group(to, ZG_FIELD);
    if ((k != ZoneKind::LrigDeck && k != ZoneKind::Check && !to_field) || (from_field && !to_field)) {
      to = state.zones.find(card.owner, ZoneKind::Exclude);
      pos = Pos::Top;
    }
  }
  // 상대 효과로 옮겨진 것(룰 처리는 아니다. PR-463 FAQ 3)
  if ((reason & REASON_EFFECT) && !(reason & REASON_RULE) && rp != kNoPlayer && rp != card.owner && from != kNoZone) {
    const ZoneKind fk = state.zones.get(from).kind, tk = state.zones.get(to).kind;
    uint8_t& m = players[card.owner].moved_by_opp_this_turn;
    if (from_field && (type_of(c) & TYPE_SIGNI) && !state.zones.has_group(to, ZG_FIELD)) m |= 1;
    if (fk == ZoneKind::Ena && tk == ZoneKind::Trash) {
      m |= 2;
      ++players[card.owner].ena_trashed_by_opp;
    }
    if (fk == ZoneKind::Hand && tk == ZoneKind::Trash) m |= 4;
  }
  // 떠나는 쪽 트리거는 이동 직전의 능력으로 판정한다(설계: LKI)
  const std::vector<EffectId> before = active_single_triggers(c);
  // 【ライズ】: 놓는 존에 시그니가 있으면 그 위에. 밑이 되는 시그니는 장을 떠난 것으로 트리거하지 않는다(용어집: ライズ)
  CardIdx base = kNoCard;
  std::vector<EffectId> base_before;
  // 2체 이상 라이즈: pick_rise가 고른 나머지 소재도 같이 밑에(그 시그니들도 장을 떠난 것으로 트리거하지 않는다)
  std::vector<std::pair<CardIdx, std::vector<EffectId>>> extra_bases;
  if (state.zones.get(to).kind == ZoneKind::Signi && occupant(to) != kNoCard && occupant(to) != c && has_rise(c)) {
    base = occupant(to);
    base_before = active_single_triggers(base);
    // 트래시·에나에서 겹치는 소재(WXEX1-35, WXK05-035)는 장에 나온 것이 아니라 트리거하지 않는다(FAQ 2·3)
    for (CardIdx m : rise_extra_)
      if (m != base && m != c && (location_of(m) & (LOCATION_SIGNI | LOCATION_TRASH | LOCATION_ENA)))
        extra_bases.push_back({m, (location_of(m) & LOCATION_SIGNI) ? active_single_triggers(m) : std::vector<EffectId>{}});
  }
  rise_extra_.clear();
  card.prev_zone = from;
  card.prev_flags = card.flags;
  card.prev_loc = set ? layer_loc(layer) : from != kNoZone && !leftover ? loc_bit(state.zones.get(from).kind) : 0;

  const PlayerId under_p = under_lrig_owner(c);  // 루리그의 아래 카드가 옮겨진다(EVENT_UNDER_LEFT)
  state.move(c, to, pos);
  // 뒤집힌 양면 카드가 장(과 뒤집는 체크 존) 밖으로 나가면 앞면으로: 양면 레조나는 루리그 덱에서 다시 어느 면으로든(WX13-005A FAQ),
  // REV:アンコーリング 「場以外の領域にあるかぎり、このカードは≪白熱する黒白≫である」(PR-Di017B)
  if (card.front && !state.zones.has_group(to, ZG_FIELD) && state.zones.get(to).kind != ZoneKind::Check) flip(c, card.front, kNoPlayer);
  if (base != kNoCard) state.stack_on(base, c);
  // 「そのシグニが場を離れる場合、追加で…公開し手札に戻す」(WX16-003): 남은 붙은 카드 중 표시된 것
  if (from_field && effects.seen(EFFECT_ATTACH_RETURN))
    for (CardIdx u : std::vector<CardIdx>(state.zones.get(from).leftovers)) {
      const auto marks = affecting(u, EFFECT_ATTACH_RETURN);
      if (marks.empty()) continue;
      const PlayerId by = marks.front()->owner_player;
      reveal({u});
      if (!move_card(u, state.zones.find(state.cards.get(u).owner, ZoneKind::Hand), REASON_EFFECT, by)) continue;
      Event ev;
      ev.code = EVENT_ATTACH_RETURNED;
      ev.cards = {u};
      ev.player = by;
      raise(ev);
    }
  for (const auto& [m, _] : extra_bases) state.stack_on(m, c);
  if (enter_down_ && state.zones.has_group(to, ZG_FIELD)) set_flags(c, state.cards.get(c).flags | CF_DOWN);

  // 효과로 메인 덱에 들어왔다(덱 → 덱 제외). 효과 처리가 끝날 때 한 번에 이벤트로 낸다
  const ZoneKind to_kind = state.zones.get(to).kind;
  if (to_kind == ZoneKind::MainDeck && (from == kNoZone || state.zones.get(from).kind != ZoneKind::MainDeck) &&
      (reason & REASON_EFFECT) && rp != kNoPlayer) {
    deck_moved_.push_back(c);
    deck_moved_effect_ = re;
    deck_moved_player_ = rp;
    if (state.cards.get(c).owner != rp) ++players[rp].opp_to_deck_this_turn;
  }
  if (to_kind == ZoneKind::Trash && from != kNoZone && state.zones.get(from).kind == ZoneKind::MainDeck) {
    ++players[card.owner].deck_trashed_this_turn;
    players[card.owner].deck_trashed_cards_this_turn.push_back(c);
  }
  if (to_kind == ZoneKind::Trash && from != kNoZone && (reason & REASON_EFFECT) && !(reason & REASON_COST)) {
    effect_trashed_.push_back(c);
    effect_trashed_effect_ = re;
    effect_trashed_player_ = rp;
  }
  if (to_kind == ZoneKind::Trash && from != kNoZone && state.zones.get(from).kind == ZoneKind::MainDeck && (reason & REASON_EFFECT)) {
    deck_trashed_.push_back(c);
    deck_moved_effect_ = re;
    deck_moved_player_ = rp;
  }

  if (to_kind == ZoneKind::Hand && from != kNoZone && (reason & REASON_EFFECT) && rp < 2) {
    effect_handed_.push_back(c);
    effect_handed_player_ = rp;
    effect_handed_effect_ = re;
  }
  if (to_kind == ZoneKind::Ena && from != kNoZone && (reason & REASON_EFFECT) && !(reason & REASON_COST) && rp < 2) {
    effect_ena_.push_back(c);
    effect_ena_player_ = rp;
    effect_ena_effect_ = re;
  }
  const bool discarded = (reason & REASON_DISCARD) && (card.prev_loc & LOCATION_HAND);
  if (discarded) {
    ++players[card.owner].discarded_this_turn;
    players[card.owner].discarded_cards_this_turn.push_back(c);
  }
  card.discard_turn = discarded ? static_cast<uint32_t>(turn_count) + 1 : 0;
  const bool to_field = state.zones.has_group(to, ZG_FIELD);
  if (to_field && !from_field) {
    card.enter_turn = static_cast<uint32_t>(turn_count) + 1;
    card.enter_by = (reason & REASON_EFFECT) && rp < 2 ? static_cast<uint8_t>(rp) : 0xFF;
    // 효과로 장에 나온 시그니: 효과 처리가 끝날 때 한 번에 EVENT_EFFECT_PLAYED
    if ((reason & REASON_EFFECT) && rp < 2 && to_kind == ZoneKind::Signi && (type_of(c) & TYPE_SIGNI)) {
      effect_played_.push_back(c);
      effect_played_player_ = rp;
      effect_played_effect_ = re;
    }
  }
  if (to_kind == ZoneKind::Signi && (card.prev_loc & LOCATION_TRASH) && (type_of(c) & TYPE_SIGNI)) ++players[card.controller].revived_this_turn;
  if (from_field && state.zones.get(to).kind == ZoneKind::Hand && (type_of(c) & TYPE_SIGNI)) ++bounced_this_turn_;
  if (from_field && to_kind == ZoneKind::Trash && (type_of(c) & TYPE_SIGNI)) ++players[card.controller].field_trashed_phase;
  if (from_field && !to_field && (type_of(c) & TYPE_SIGNI) && card.host == kNoCard) players[card.controller].left_field_phase.push_back(c);
  if (to_kind == ZoneKind::Ena && (from == kNoZone || state.zones.get(from).kind != ZoneKind::Ena)) {
    ena_log_[state.zones.get(to).owner].emplace_back(c, card.prev_loc);
    if (reason & (REASON_COST | REASON_EFFECT)) ena_log_ce_[state.zones.get(to).owner].emplace_back(c, card.prev_loc);
  }
  Event ev;
  ev.cards = {c};
  ev.player = card.controller;
  ev.reason = reason;
  ev.reason_player = rp;
  ev.reason_effect = re;

  // 「ライフクロスが他の領域に移動したとき」(WXK08-028): 크러시·효과 모두
  if (from != kNoZone && state.zones.get(from).kind == ZoneKind::LifeCloth && state.zones.get(to).kind != ZoneKind::LifeCloth) {
    if (rp != card.owner && ((reason & REASON_EFFECT) || crushing_by_effect_))
      ++players[card.owner].opp_effect_life_left_this_turn;
    Event left = ev;
    left.code = EVENT_LIFE_LEFT;
    left.player = card.owner;
    collect(left, nullptr);
  }
  if (from_field && !to_field && !set) {  // 【トラップ】·【シード】는 시그니가 아니다
    ev.code = EVENT_LEAVE_FIELD;
    collect(ev, &before);
  }
  if (to_field && !from_field) {
    ev.code = EVENT_ON_PLAY;
    ev.value = play_value_;
    collect(ev, nullptr);
    ev.value = 0;
  }
  switch (state.zones.get(to).kind) {
    case ZoneKind::Trash: ev.code = EVENT_TO_TRASH; break;
    case ZoneKind::Ena: ev.code = EVENT_TO_ENA; break;
    case ZoneKind::LrigTrash: ev.code = EVENT_TO_LTRASH; break;
    case ZoneKind::Hand: ev.code = EVENT_TO_HAND; break;
    case ZoneKind::Beat: ev.code = EVENT_BEAT; break;
    case ZoneKind::LifeCloth:
      // 라이프 클로스 안에서 순서를 바꾼 것은 「加えられた」가 아니다(WD06-007 FAQ 2)
      ev.code = (from != kNoZone && state.zones.get(from).kind == ZoneKind::LifeCloth) ? 0 : EVENT_LIFE_ADDED;
      ev.player = card.owner;
      break;
    default: ev.code = 0;
  }
  if (ev.code) collect(ev, &before);
  if (from != kNoZone && state.zones.get(from).kind == ZoneKind::Ena && to_kind != ZoneKind::Ena) {
    Event el = ev;
    el.code = EVENT_ENA_LEFT;
    el.player = card.owner;
    collect(el, nullptr);
  }
  if (under_p != kNoPlayer) {
    Event ul = ev;
    ul.code = EVENT_UNDER_LEFT;
    ul.player = under_p;
    collect(ul, nullptr);
  }
  if (base != kNoCard) {
    Event rise;
    rise.code = EVENT_RISEN;
    rise.cards = {base};
    rise.player = card.controller;
    rise.reason = reason;
    rise.reason_player = rp;
    rise.source = c;
    collect(rise, &base_before);
    for (const auto& [m, before_m] : extra_bases) {
      if (before_m.empty()) continue;
      rise.cards = {m};
      collect(rise, &before_m);
    }
  }
  return true;
}

// EFFECT_NO_MOVE로 이 이동이 막히는가(막는 효과, 없으면 nullptr). value(e, c, to_loc, reason, rp)가 없으면 효과에 의한 이동만 막는다
Effect* Duel::move_blocked(CardIdx c, uint32_t to_loc, uint32_t reason, PlayerId rp) {
  if (!effects.seen(EFFECT_NO_MOVE)) return nullptr;
  const bool on_field = location_of(c) & LOCATION_SZONE;
  for (Effect* e : affecting(c, EFFECT_NO_MOVE)) {
    bool hit;
    if (e->value_ref) hit = call_no_move(e->value_ref, e->id, c, to_loc, reason, rp);
    else if (e->value == 0) hit = (reason & REASON_EFFECT) != 0;
    else
      hit = ((e->value & NOMOVE_BANISH) && (reason & REASON_BANISH)) || ((e->value & NOMOVE_BOUNCE) && on_field && (to_loc & LOCATION_HAND)) ||
            ((e->value & NOMOVE_SELF_TRASH) && on_field && (to_loc & LOCATION_TRASH) && (reason & (REASON_EFFECT | REASON_COST)) &&
             rp == state.cards.get(c).controller);
    if (hit) return e;
  }
  return nullptr;
}

bool Duel::banish_blocked(CardIdx c, uint32_t reason, PlayerId rp) {
  Effect* b = move_blocked(c, LOCATION_ENA, reason | REASON_BANISH, rp);
  if (b && (b->property & EFFECT_FLAG_NEXT_USE)) delete_effect(b->id);
  return b != nullptr;
}

bool Duel::has_no_move(CardIdx c, int32_t kind) {
  if (!effects.seen(EFFECT_NO_MOVE)) return false;
  for (Effect* e : affecting(c, EFFECT_NO_MOVE))
    if (!e->value_ref && (e->value & kind)) return true;
  return false;
}

std::vector<Effect*> Duel::redirects_of(CardIdx c) {
  std::vector<Effect*> list = affecting(c, EFFECT_MOVE_REDIRECT);
  // 플레이어에 건 것((1,0)·(0,1)처럼 범위가 플레이어 표시)만. 위치 범위·대상 필터가 있으면 카드 대상이라 위에서 본다
  for (Effect* e : player_effects(state.cards.get(c).controller, EFFECT_MOVE_REDIRECT))
    if (player_form(*e) && std::find(list.begin(), list.end(), e) == list.end())
      list.push_back(e);
  return list;
}

Task<> Duel::choose_redirect(CardIdx c, uint32_t to_loc, uint32_t reason, PlayerId rp, CardIdx killer) {
  if (!effects.seen(EFFECT_MOVE_REDIRECT)) co_return;
  std::vector<EffectId> opts;
  Request r;
  const CardIdx saved = banisher;
  banisher = killer;
  for (Effect* e : redirects_of(c)) {
    if (!e->value_ref) continue;
    const auto [loc, bottom] = call_redirect(e->value_ref, e->id, c, location_of(c), to_loc, reason, rp);
    if (!loc || loc == to_loc || std::popcount(loc) != 1) continue;
    opts.push_back(e->id);
    r.option_descs.push_back(desc_of(e->id));
  }
  banisher = saved;
  if (opts.size() < 2) co_return;
  r.type = ReqType::SelectOption;
  r.player = state.cards.get(c).controller;
  r.hint = HINT_SCRIPT;
  r.source = c;
  for (size_t i = 0; i < opts.size(); ++i) r.options.push_back(static_cast<uint32_t>(i));
  redirect_first_[c] = opts[(co_await ask(std::move(r))).picks[0]];
}

// 바니시: 에나 존으로(용어집: バニッシュ)
bool Duel::banish(CardIdx c, uint32_t reason, PlayerId rp, EffectId re, CardIdx by, bool shoot, bool stay) {
  struct Forget { Duel& d; CardIdx c; ~Forget() { d.redirect_first_.erase(c); } } forget{*this, c};  // 막혀도 고른 것을 남기지 않는다
  // 「バニッシュされない」·「次にバニッシュされる場合、バニッシュされない」(EFFECT_NO_MOVE + REASON_BANISH, 「次に」는 한 번 막고 지워진다 WX15-010)
  if (banish_blocked(c, reason, rp)) return false;
  if (const Effect* src = effects.get(re); src && (reason & REASON_EFFECT) && (immune(c, *src) || banish_immune(c, *src))) return false;
  // 놓이는 곳은 에나. 「…代わりにトラッシュ」 등은 EFFECT_MOVE_REDIRECT가 바꾼다(이유에 REASON_BANISH).
  // 「このシグニによってバニッシュされる場合」(WX09-022)를 위해 이동하는 동안 바니시한 카드(배틀은 by, 효과는 그 효과의 카드)를 둔다
  CardIdx killer = by;
  if (killer == kNoCard)
    if (const Effect* src = effects.get(re)) killer = src->handler;
  // 【シュート】(배틀한 시그니가 가졌다): 에나 대신 트래시. 놓이는 곳만 바뀌고 바니시는 한 것(WX24-P1-039 FAQ 1)
  const ZoneKind to = shoot ? ZoneKind::Trash : ZoneKind::Ena;
  const Card& card = state.cards.get(c);
  const std::vector<EffectId> before = active_single_triggers(c);
  Event ev;
  ev.code = EVENT_BANISHED;
  ev.value = level_of(c);  // 바니시되기 직전의 레벨
  ev.cards = {c};
  ev.player = card.controller;
  ev.reason = reason;
  ev.reason_player = rp;
  ev.reason_effect = re;
  // 「シグニが…バニッシュしたとき」: 배틀한 시그니나, 장에 있는 시그니의 능력(WX07-036 FAQ, WXK09-048 FAQ)
  if (by == kNoCard && (reason & REASON_EFFECT))
    if (const Effect* e = effects.get(re); e && e->handler != kNoCard && (location_of(e->handler) & LOCATION_SZONE))
      by = e->handler;
  ++players[card.controller].banished_this_turn;
  banisher = killer;
  if (!stay) move_card(c, state.zones.find(card.owner, to), reason | REASON_BANISH, rp, Pos::Top, re);
  ev.source = banisher = by;
  collect(ev, &before);
  banisher = kNoCard;
  return true;
}

std::vector<Cid> Duel::name_keys(CardIdx c) {
  auto key = [&](CardIdx x) {
    const Cid t = text_of(x);
    const Cid alias = data(t).alias;
    return alias ? alias : t;
  };
  std::vector<Cid> out{key(c)};
  // 「…と同じカード名としても扱う」: 자기 루리그 트래시에서 필터에 맞는 카드의 이름도 가진다(WX24-P4-011 FAQ 1)
  if (effects.seen(EFFECT_ADD_NAME))
    for (Effect* e : affecting(c, EFFECT_ADD_NAME)) {
      const EffectId id = e->id;
      const int ref = e->target_ref;
      const PlayerId p = state.cards.get(c).controller;
      for (CardIdx l : state.zones.get(state.zones.find(p, ZoneKind::LrigTrash)).cards)
        if (l != c && (!ref || call_filter(ref, id, l))) out.push_back(key(l));
    }
  return out;
}

bool Duel::all_lrig_names(CardIdx c) {
  return effects.seen(EFFECT_ALL_NAMES) && (location_of(c) & LOCATION_FIELD) && has_keyword(c, EFFECT_ALL_NAMES);
}

bool Duel::same_name(CardIdx a, CardIdx b) {
  if ((all_lrig_names(a) && (type_of(b) & TYPE_LRIG)) || (all_lrig_names(b) && (type_of(a) & TYPE_LRIG))) return true;
  const auto ka = name_keys(a), kb = name_keys(b);
  return std::any_of(ka.begin(), ka.end(), [&](Cid k) { return std::find(kb.begin(), kb.end(), k) != kb.end(); });
}

void Duel::blood_arm(CardIdx host, CardIdx from, PlayerId rp) {
  state.put_under(from, host);
  Card& h = state.cards.get(host);
  if (h.flags & CF_BLOOD) return;  // 이미 血晶武装状態면 「なったとき」는 트리거하지 않는다(WDK08-L01 FAQ 2)
  set_flags(host, h.flags | CF_BLOOD);
  Event ev;
  ev.code = EVENT_BLOOD_ARMED;
  ev.cards = {host};
  ev.player = h.controller;
  ev.reason_player = rp;
  raise(ev);
}

std::vector<CardIdx> Duel::ena_charge(PlayerId p, uint32_t n, uint32_t reason, PlayerId rp, EffectId re) {
  const ZoneId deck = state.zones.find(p, ZoneKind::MainDeck);
  const ZoneId ena = state.zones.find(p, ZoneKind::Ena);
  std::vector<CardIdx> moved;
  while (moved.size() < n) {
    const CardIdx c = top_of(deck);
    if (c == kNoCard) break;  // 도중에 덱이 없어지면 거기서 끝(WXDi-D01-013 FAQ 1). 리프레시는 룰 처리에서
    move_card(c, ena, reason, rp, Pos::Top, re);
    moved.push_back(c);
  }
  return moved;
}

void Duel::flush_deck_moves() {
  if (!effect_handed_.empty()) {
    Event ev;
    ev.code = EVENT_EFFECT_TO_HAND;
    ev.cards = std::exchange(effect_handed_, {});
    ev.reason = REASON_EFFECT;
    ev.reason_player = effect_handed_player_;
    ev.reason_effect = effect_handed_effect_;
    ev.player = effect_handed_player_;
    raise(ev);
  }
  if (!effect_ena_.empty()) {
    Event ev;
    ev.code = EVENT_EFFECT_TO_ENA;
    ev.cards = std::exchange(effect_ena_, {});
    ev.reason = REASON_EFFECT;
    ev.reason_player = effect_ena_player_;
    ev.reason_effect = effect_ena_effect_;
    ev.player = effect_ena_player_;
    raise(ev);
  }
  if (!effect_played_.empty()) {
    Event ev;
    ev.code = EVENT_EFFECT_PLAYED;
    ev.cards = std::exchange(effect_played_, {});
    ev.reason = REASON_EFFECT;
    ev.reason_player = effect_played_player_;
    ev.reason_effect = effect_played_effect_;
    ev.player = effect_played_player_;
    raise(ev);
  }
  if (!effect_trashed_.empty()) {
    Event ev;
    ev.code = EVENT_EFFECT_TO_TRASH;
    ev.cards = std::exchange(effect_trashed_, {});
    ev.reason = REASON_EFFECT;
    ev.reason_player = effect_trashed_player_;
    ev.reason_effect = effect_trashed_effect_;
    ev.player = effect_trashed_player_;
    raise(ev);
  }
  if (!deck_trashed_.empty()) {
    Event ev;
    ev.code = EVENT_DECK_TO_TRASH;
    ev.cards = std::exchange(deck_trashed_, {});
    ev.reason = REASON_EFFECT;
    ev.reason_player = deck_moved_player_;
    ev.reason_effect = deck_moved_effect_;
    ev.player = deck_moved_player_;
    raise(ev);
  }
  if (deck_moved_.empty()) return;
  Event ev;
  ev.code = EVENT_MOVED_TO_DECK;
  ev.cards = std::exchange(deck_moved_, {});
  ev.reason = REASON_EFFECT;
  ev.reason_player = deck_moved_player_;
  ev.reason_effect = deck_moved_effect_;
  ev.player = deck_moved_player_;
  raise(ev);
}

void Duel::move_to_deck_position(CardIdx c, uint32_t n, uint32_t reason, PlayerId rp, EffectId re) {
  const ZoneId deck = state.zones.find(state.cards.get(c).owner, ZoneKind::MainDeck);
  const size_t before = state.zones.get(deck).cards.size();
  if (n <= 1) {
    move_card(c, deck, reason, rp, Pos::Top, re);
    return;
  }
  if (before < n - 1) {
    move_card(c, deck, reason, rp, Pos::Bottom, re);
    return;
  }
  move_card(c, deck, reason, rp, Pos::Top, re);
  // 맨 위(back)에 놓인 것을 위에서 n번째로. 다른 카드는 아무도 보지 못하고 순서도 바뀌지 않는다(WDK09-011 FAQ 3)
  auto& cards = state.zones.get(deck).cards;
  // 덱에 놓이지 않았으면(레조나는 루리그 덱으로, 이동 금지·대체 등) 끝. 용어집: レゾナ 2
  if (cards.empty() || cards.back() != c) return;
  cards.pop_back();
  cards.insert(cards.end() - static_cast<std::ptrdiff_t>(n - 1), c);
}

uint32_t Duel::draw(PlayerId p, uint32_t n, uint32_t reason) {
  const ZoneId deck = state.zones.find(p, ZoneKind::MainDeck);
  const ZoneId hand = state.zones.find(p, ZoneKind::Hand);
  uint32_t drawn = 0;
  // 「カードを合計Ｎ枚までしか引けない」(WXEX1-10)
  if (effects.seen(EFFECT_DRAW_LIMIT))
    for (Effect* e : player_effects(p, EFFECT_DRAW_LIMIT)) {
      const uint32_t cap = static_cast<uint32_t>(std::max(0, e->value));
      // label PHASE_DRAW: 「ドローフェイズの間にカードを合計Ｎ枚までしか引けない」(WX25-P2-TK05). 드로 페이즈에 뽑은 것만 센다
      if (e->label == static_cast<int64_t>(PHASE_DRAW) && phase != PHASE_DRAW) continue;
      const uint32_t done = e->label == static_cast<int64_t>(PHASE_DRAW) ? players[p].drawn_this_turn - players[p].drawn_nonphase_this_turn
                                                                         : players[p].drawn_this_turn;
      n = std::min(n, cap > done ? cap - done : 0u);
    }
  Event ev;
  ev.code = EVENT_DRAW;
  ev.player = p;
  ev.reason = reason;
  for (; drawn < n; ++drawn) {
    CardIdx c = top_of(deck);
    if (c == kNoCard) break;  // 0장이면 더 못 뽑는다. 리프레시는 룰 처리에서
    if (!move_card(c, hand, reason, p)) break;  // 패에 넣을 수 없다(WX05-022)
    ev.cards.push_back(c);
  }
  players[p].drawn_this_turn += drawn;
  if (drawn) {
    if (phase == PHASE_ATTACK) players[p].drawn_attack_this_turn += drawn;
    if (phase != PHASE_DRAW) players[p].drawn_nonphase_this_turn += drawn;
    ev.value = static_cast<int32_t>(drawn);
    raise(ev);
    const std::vector<CardIdx> cards = ev.cards;
    for (CardIdx c : cards) {
      ev.code = EVENT_DRAW_ONE;
      ev.cards = {c};
      ev.value = 1;
      raise(ev);
    }
  }
  return drawn;
}

void Duel::restore_zone(ZoneId z) {
  state.zones.set_absent(z, false);
  msg_zones();
}

void Duel::remove_zone(ZoneId z, PlayerId rp, EffectId re) {
  Zone& zone = state.zones.get(z);
  auto trash_of = [&](CardIdx c) { return state.zones.find(state.cards.get(c).owner, ZoneKind::Trash); };
  // 시그니 → 그 아래 카드·붙은 카드(이동하면 leftovers로 남는다) → 트랩
  // 존이 없어지는 것이라 「効果を受けない」 시그니도 남지 못한다
  for (CardIdx c : std::vector<CardIdx>(zone.cards))
    if (!move_card(c, trash_of(c), REASON_EFFECT, rp, Pos::Top, re)) move_card(c, trash_of(c), REASON_RULE, rp);
  for (CardIdx c : std::vector<CardIdx>(zone.leftovers)) {
    const bool lrig = data(state.cards.get(c).cid).type & (TYPE_LRIG | TYPE_ASSIST_LRIG);
    move_card(c, lrig ? state.zones.find(state.cards.get(c).owner, ZoneKind::LrigTrash) : trash_of(c), REASON_RULE, rp);
  }
  std::vector<CardIdx> faced;  // 뒷면 층(옮기면 맵이 바뀌므로 먼저 모은다)
  for (const auto& [l, c] : zone.layers) faced.push_back(c);
  for (CardIdx c : faced) move_card(c, trash_of(c), REASON_EFFECT, rp, Pos::Top, re);
  // 【ゲート】·【ウィルス】는 카드가 아니라 그냥 사라진다(WXK03-005 FAQ 5)
  for (bool* mark : {&zone.gate, &zone.virus})
    if (*mark) {
      *mark = false;
      msg_marker(z, mark == &zone.gate ? 1 : 2);
    }
  state.zones.set_absent(z, true);
  msg_zones();
}

}  // namespace wx
