#include "duel.h"

#include <lua.h>

#include <algorithm>

#include "cost.h"

namespace wx {

Duel::Duel(DuelConfig cfg) : state(cfg.seed), cfg_(std::move(cfg)) {
  strings_.push_back("");  // id 0 = 빈 문자열
  state.on_move = [this](const MoveRecord& r) { on_move(r); };
  state.on_shuffle = [this](ZoneId z) { on_shuffle(z); };
  if (cfg_.reset_message) msg_reset();
  msg_zones();
  init_lua();
}

Duel::~Duel() {
  // 멈춘 코루틴 프레임(Lua 스레드 참조 등)을 Lua 상태보다 먼저 없앤다. 선택 요청 도중에 닫혀도 안전하게
  resume_at_ = {};
  root_ = Task<>{};
  // 요청의 검증 함수도 Lua 참조를 쥐고 있다
  pending_req_.reset();
  lua_request.reset();
  lua_reply = nullptr;
  if (L_) lua_close(L_);
}

const CardData& Duel::data(Cid cid) {
  auto it = data_.find(cid);
  if (it != data_.end()) return it->second;
  CardData d;
  d.cid = cid;
  if (!cfg_.card_data || !cfg_.card_data(cid, d)) log("카드 데이터 없음: cid " + std::to_string(cid));
  d.cid = cid;
  return data_.emplace(cid, std::move(d)).first->second;
}

bool Duel::has_data(Cid cid) {
  CardData d;
  return cid && cfg_.card_data && cfg_.card_data(cid, d);
}

void Duel::log(const std::string& msg) const {
  if (cfg_.log) cfg_.log(msg);
}

uint32_t Duel::intern(const std::string& s) {
  auto it = string_ids_.find(s);
  if (it != string_ids_.end()) return it->second;
  uint32_t id = static_cast<uint32_t>(strings_.size());
  strings_.push_back(s);
  string_ids_.emplace(s, id);
  return id;
}

CardIdx Duel::new_card(Cid cid, PlayerId owner, ZoneId zone, Pos pos, uint16_t print) {
  CardIdx c = state.create_card(cid, owner, zone, pos, print);
  run_initial_effect(c, cid, kNoEffect);
  return c;
}

void Duel::set_deck(PlayerId p, const std::vector<Cid>& main, const std::vector<Cid>& lrig,
                    const std::vector<uint16_t>& main_prints, const std::vector<uint16_t>& lrig_prints) {
  auto print = [](const std::vector<uint16_t>& v, size_t i) -> uint16_t { return i < v.size() ? v[i] : 1; };
  for (size_t i = 0; i < main.size(); ++i)
    new_card(main[i], p, state.zones.find(p, ZoneKind::MainDeck), Pos::Top, print(main_prints, i));
  for (size_t i = 0; i < lrig.size(); ++i)
    new_card(lrig[i], p, state.zones.find(p, ZoneKind::LrigDeck), Pos::Top, print(lrig_prints, i));
}

CardIdx Duel::occupant(ZoneId z) const {
  const Zone& zone = state.zones.get(z);
  return zone.cards.empty() ? kNoCard : zone.cards.back();
}

CardIdx Duel::top_of(ZoneId z) const { return occupant(z); }

CardIdx Duel::center_lrig(PlayerId p) const { return occupant(state.zones.find(p, ZoneKind::LrigCenter)); }

// 센터 리미트 + 어시스트 리미트(용어집: リミット)
int32_t Duel::total_limit(PlayerId p) {
  int32_t sum = 0;
  for (ZoneId z : state.zones.in_group(p, ZG_LRIG)) {
    const ZoneKind k = state.zones.get(z).kind;
    CardIdx c = occupant(z);
    if (c != kNoCard && (k == ZoneKind::LrigCenter || k == ZoneKind::LrigAssist)) sum += limit_of(c);
  }
  return sum;
}

// 한정 조건이 센터 루리그의 루리그 타입과 맞는가(용어집: 限定条件, ルール処理 9)
bool Duel::limit_cond_ok(CardIdx c, PlayerId p) {
  auto ok = [&](const std::vector<uint32_t>& conds) {
    if (conds.empty()) return true;
    CardIdx center = center_lrig(p);
    if (center == kNoCard) return false;
    for (uint32_t t : lrig_types_of(center))
      if (std::find(conds.begin(), conds.end(), t) != conds.end()) return true;
    return false;
  };
  // 「…の限定条件を無視して場に出すことができる」(WX14-003, WXK09-001)
  if (effects.seen(EFFECT_IGNORE_LIMIT_CARD) && (type_of(c) & TYPE_SIGNI))
    for (Effect* e : player_effects(p, EFFECT_IGNORE_LIMIT_CARD))
      if (!e->target_ref || call_filter(e->target_ref, e->id, c)) return true;
  if (!ok(data(text_of(c)).limit_cond)) return false;
  // 「…の能力と、限定条件を得る」(WX21-024 FAQ 2): 얻은 한정 조건도 각각 맞아야 한다
  if (effects.seen(EFFECT_GAIN_ABILITIES)) {
    std::vector<EffectId> holds;
    effects.for_each([&](Effect& e) {
      if (e.code == EFFECT_GAIN_ABILITIES && e.handler == c && e.label && !(e.target_self & LOCATION_LTRASH) && effect_live(e)) holds.push_back(e.id);
    });
    for (EffectId id : holds) {
      Effect& e = *effects.get(id);
      if (!ability_active(e)) continue;
      for (CardIdx u : state.cards.get(c).under)
        if ((!e.target_ref || call_filter(e.target_ref, e.id, u)) && !ok(data(text_of(u)).limit_cond)) return false;
    }
  }
  return true;
}

// 메인 페이즈에 패에서 시그니를 낼 수 있는가(용어집: メインフェイズ 1, リミット)
bool Duel::can_play_signi(CardIdx c, ZoneId z) {
  const Card& card = state.cards.get(c);
  const Zone& zone = state.zones.get(z);
  if (zone.kind != ZoneKind::Signi || zone.absent || zone.owner != card.controller) return false;
  if (!(type_of(c) & TYPE_SIGNI) || has_keyword(c, EFFECT_CANNOT_PLAY)) return false;
  CardIdx center = center_lrig(card.controller);
  if (center == kNoCard || level_of(c) > level_of(center)) return false;
  return zone_ok(c, z, card.controller) && limit_cond_ok(c, card.controller);
}

Effect* Duel::rise_effect(CardIdx c, ZoneId z, PlayerId p, const std::function<bool(const std::vector<CardIdx>&)>* accept) {
  const Zone& zone = state.zones.get(z);
  const CardIdx o = occupant(z);
  if (zone.kind != ZoneKind::Signi || zone.absent || zone.owner != p || o == kNoCard || o == c || !state.cards.get(o).face_up)
    return nullptr;
  for (Effect* e : affecting(c, EFFECT_RISE)) {
    if (e->target_ref && !call_filter(e->target_ref, e->id, o)) continue;
    const size_t need = e->value > 1 ? static_cast<size_t>(e->value - 1) : 0;
    if (need == 0 && !e->check_ref && (!accept || (*accept)({}))) return e;
    // 조합을 다 본다(시그니 존은 3개)
    const auto cand = rise_candidates(c, z, p, *e);
    std::vector<CardIdx> pick;
    std::function<bool(size_t)> go = [&](size_t i) -> bool {
      if (pick.size() == need) return rise_mats_ok(z, *e, pick) && (!accept || (*accept)(pick));
      for (size_t j = i; j < cand.size(); ++j) {
        pick.push_back(cand[j]);
        if (go(j + 1)) return true;
        pick.pop_back();
      }
      return false;
    };
    if (go(0)) return e;
  }
  return nullptr;
}

std::vector<CardIdx> Duel::rise_candidates(CardIdx c, ZoneId z, PlayerId p, const Effect& e) {
  std::vector<CardIdx> out;
  if (e.target_self) {
    for (CardIdx x : cards_in(p, e.target_self, 0))
      if (x != c && (!e.target_ref || call_filter(e.target_ref, e.id, x))) out.push_back(x);
    return out;
  }
  for (ZoneId s : state.zones.zones_of(p, ZoneKind::Signi)) {
    const CardIdx o = occupant(s);
    if (s == z || o == kNoCard || o == c || !state.cards.get(o).face_up) continue;
    if (!e.target_ref || call_filter(e.target_ref, e.id, o)) out.push_back(o);
  }
  return out;
}

bool Duel::rise_mats_ok(ZoneId z, const Effect& e, const std::vector<CardIdx>& extra) {
  std::vector<CardIdx> g{occupant(z)};
  g.insert(g.end(), extra.begin(), extra.end());
  return !e.check_ref || call_group_check(e.check_ref, g);
}

std::string Duel::zone_lock_cost(PlayerId p, ZoneId z) {
  std::string cost;
  if (effects.seen(EFFECT_ZONE_LOCK))
    for (Effect* e : player_effects(p, EFFECT_ZONE_LOCK))
      if (!e->value_ref && e->value == static_cast<int64_t>(z)) cost += e->ena_cost;
  return cost;
}

bool Duel::zone_locked(CardIdx c, ZoneId z, PlayerId p) {
  if (effects.seen(EFFECT_ZONE_LOCK))
    for (Effect* e : player_effects(p, EFFECT_ZONE_LOCK))
      if (e->ena_cost.empty() && eval_value(*e, c) == static_cast<int32_t>(z)) return true;
  return false;
}

int32_t Duel::signi_limit(PlayerId p) {
  int32_t n = 3;
  for (Effect* e : player_effects(p, EFFECT_SIGNI_LIMIT)) n = std::min(n, static_cast<int32_t>(e->value));
  return n;
}

bool Duel::play_limit_ok(CardIdx c, ZoneId z, PlayerId p, const std::vector<CardIdx>& extra) {
  int32_t sum = limit_cost_of(c);
  for (ZoneId s : state.zones.zones_of(p, ZoneKind::Signi))
    if (CardIdx o = occupant(s); o != kNoCard && o != c && s != z && std::find(extra.begin(), extra.end(), o) == extra.end())
      sum += limit_cost_of(o);
  return sum <= total_limit(p);
}

bool Duel::zone_ok(CardIdx c, ZoneId z, PlayerId p) {
  const bool rise = has_rise(c);
  // 2체 이상 라이즈는 리미트 안에 드는 소재 조합이 있어야 한다(그 소재들은 밑에 놓여 세지 않는다)
  const std::function<bool(const std::vector<CardIdx>&)> limit_ok = [&](const std::vector<CardIdx>& extra) {
    return play_limit_ok(c, z, p, extra);
  };
  if (rise ? !rise_effect(c, z, p, &limit_ok) : !state.zones.get(z).cards.empty()) return false;
  // 「シグニを１体しか場に出すことができない」(WX04-005)
  if (!rise && effects.seen(EFFECT_SIGNI_LIMIT)) {
    int32_t n = 0;
    for (ZoneId s : state.zones.zones_of(p, ZoneKind::Signi))
      if (occupant(s) != kNoCard) ++n;
    if (n >= signi_limit(p)) return false;
  }
  // 「…シグニゾーンにシグニを新たに配置することができない」(WX08-032)
  // ena_cost가 있으면 「…を支払わないかぎり…配置できない」: 낼 수 있으면 놓고 놓을 때 낸다(WXDi-P11-009 FAQ 2).
  // value가 함수면 (e, 놓을 카드) → 막는 존(「中央のシグニゾーンにレベル３以上のシグニを」 WXDi-P14-068, 막지 않으면 -1)
  if (effects.seen(EFFECT_ZONE_LOCK)) {
    if (zone_locked(c, z, p)) return false;
    if (const std::string cost = zone_lock_cost(p, z); !cost.empty() && !can_pay(p, cost)) return false;
  }
  if (!rise && !play_limit_ok(c, z, p, {})) return false;
  if (!rise) return front_ok(p, z, c);
  // 정면 강제(EFFECT_MUST_FRONT): 라이즈할 수 있는 정면 존이 있으면 그중 하나에
  bool forced = false;
  for (ZoneId s : state.zones.zones_of(opponent(p), ZoneKind::Signi)) {
    const CardIdx o = occupant(s);
    const ZoneId f = state.zones.front(s);
    if (o == kNoCard || f == kNoZone || !has_keyword(o, EFFECT_MUST_FRONT) || !rise_ok(c, f, p)) continue;
    if (f == z) return true;
    forced = true;
  }
  return !forced;
}

// 「対戦相手がシグニを配置する場合、可能ならばこのシグニの正面に配置しなければならない」(EFFECT_MUST_FRONT):
// 그런 상대 시그니의 정면 중 빈 칸이 하나라도 있으면 p는 그 칸들에만 놓는다. 여럿이면 p가 고른다(WD07-009 FAQ 1).
// 놓을 수 없는 칸(잠김)이나 놓는 데 코스트가 드는 칸(「…を支払わないかぎり配置できない」)은 강제하지 않는다(WXDi-P03-043 FAQ 1·4)
bool Duel::front_ok(PlayerId p, ZoneId z, CardIdx c) {
  bool forced = false;
  for (ZoneId s : state.zones.zones_of(opponent(p), ZoneKind::Signi)) {
    CardIdx o = occupant(s);
    if (o == kNoCard || !has_keyword(o, EFFECT_MUST_FRONT)) continue;
    const ZoneId f = state.zones.front(s);
    if (f == kNoZone || state.zones.get(f).absent || !state.zones.get(f).cards.empty()) continue;
    if (effects.seen(EFFECT_ZONE_LOCK) && ((c != kNoCard && zone_locked(c, f, p)) || !zone_lock_cost(p, f).empty())) continue;
    if (f == z) return true;
    forced = true;
  }
  return !forced;
}

int Duel::lrig_count(PlayerId p) const {
  int n = 0;
  for (ZoneId z : state.zones.in_group(p, ZG_LRIG)) {
    const ZoneKind k = state.zones.get(z).kind;
    if ((k == ZoneKind::LrigCenter || k == ZoneKind::LrigAssist) && occupant(z) != kNoCard) ++n;
  }
  return n;
}

bool Duel::same_team(PlayerId p) {
  std::vector<CardIdx> lrigs;
  for (ZoneId z : state.zones.in_group(p, ZG_LRIG)) {
    const ZoneKind k = state.zones.get(z).kind;
    if ((k == ZoneKind::LrigCenter || k == ZoneKind::LrigAssist) && occupant(z) != kNoCard) lrigs.push_back(occupant(z));
  }
  if (lrigs.size() != 3) return false;
  for (const auto& team : data(text_of(lrigs[0])).teams)
    if (team_ok(p, team)) return true;
  return false;
}

bool Duel::team_ok(PlayerId p, const std::string& team) {
  int n = 0;
  for (ZoneId z : state.zones.in_group(p, ZG_LRIG)) {
    const ZoneKind k = state.zones.get(z).kind;
    if (k != ZoneKind::LrigCenter && k != ZoneKind::LrigAssist) continue;
    const CardIdx c = occupant(z);
    if (c == kNoCard) continue;
    const auto& teams = data(text_of(c)).teams;
    if (std::find(teams.begin(), teams.end(), team) == teams.end()) return false;
    ++n;
  }
  return n == 3;
}

std::vector<ZoneId> Duel::signi_zones_for(CardIdx c, PlayerId p) {
  std::vector<ZoneId> out;
  const CardIdx center = center_lrig(p);
  if (center == kNoCard || !(type_of(c) & TYPE_SIGNI) || level_of(c) > level_of(center)) return out;
  if (!limit_cond_ok(c, p) || has_keyword(c, EFFECT_CANNOT_PLAY)) return out;
  for (ZoneId z : state.zones.zones_of(p, ZoneKind::Signi))
    if (!state.zones.get(z).absent && zone_ok(c, z, p)) out.push_back(z);
  return out;
}

void Duel::confirm(PlayerId p, const std::vector<CardIdx>& cards) {
  for (CardIdx c : cards) {
    state.cards.get(c).known_by |= static_cast<uint8_t>(1u << p);
    msg_reveal(c);
  }
}

void Duel::reveal(const std::vector<CardIdx>& cards) {
  for (CardIdx c : cards) {
    state.cards.get(c).known_by = 0b11;
    msg_reveal(c, true);
  }
}

bool Duel::attach_acce(CardIdx c, CardIdx host) {
  const Card& card = state.cards.get(c);
  if (c == host || card.zone == kNoZone || card.host != kNoCard || state.is_leftover(c)) return false;
  if (!(location_of(host) & LOCATION_SZONE) || !state.cards.get(host).face_up || state.acce_count(host) >= acce_cap(host)) return false;
  state.attach(c, host, true);
  Event ev;
  ev.code = EVENT_ACCE;
  ev.cards = {host};
  ev.player = state.cards.get(host).controller;
  raise(ev);
  return true;
}

std::pair<std::string, uint32_t> Duel::attack_cost(CardIdx c) {
  std::pair<std::string, uint32_t> out;
  if (!effects.seen(EFFECT_ATTACK_COST)) return out;
  for (Effect* e : affecting(c, EFFECT_ATTACK_COST)) {
    out.first += e->ena_cost;
    out.second += static_cast<uint32_t>(std::max(0, e->value));
  }
  return out;
}

bool Duel::attack_cost_ok(CardIdx c) {
  const auto [ena, discard] = attack_cost(c);
  const PlayerId p = state.cards.get(c).controller;
  return (ena.empty() || can_pay(p, ena)) &&
         state.zones.get(state.zones.find(p, ZoneKind::Hand)).cards.size() >= discard;
}

size_t Duel::acce_cap(CardIdx host) {
  size_t cap = 1;
  if (effects.seen(EFFECT_ACCE_LIMIT))
    for (Effect* e : affecting(host, EFFECT_ACCE_LIMIT)) {
      if (e->value <= 0) return SIZE_MAX;
      cap = std::max(cap, static_cast<size_t>(e->value));
    }
  return cap;
}

bool Duel::attach_charm(CardIdx c, CardIdx host) {
  const Card& card = state.cards.get(c);
  if (c == host || card.zone == kNoZone || card.host != kNoCard || state.is_leftover(c)) return false;
  if (!(location_of(host) & LOCATION_SZONE) || !state.cards.get(host).face_up || state.charm_of(host) != kNoCard) return false;
  state.attach(c, host);
  state.cards.get(c).charm = true;
  return true;
}

PlayerId Duel::under_lrig_owner(CardIdx c) const {
  const Card& card = state.cards.get(c);
  if (card.host == kNoCard || card.acce || card.charm || card.soul) return kNoPlayer;
  if (!(location_of(card.host) & (LOCATION_LRIG | LOCATION_ASSIST))) return kNoPlayer;
  const auto& u = state.cards.get(card.host).under;
  return std::find(u.begin(), u.end(), c) != u.end() ? state.cards.get(card.host).controller : kNoPlayer;
}

void Duel::raise_under_left(CardIdx c, PlayerId p) {
  Event ev;
  ev.code = EVENT_UNDER_LEFT;
  ev.cards = {c};
  ev.player = p;
  raise(ev);
}

bool Duel::attach_soul(CardIdx c, CardIdx host) {
  const Card& card = state.cards.get(c);
  if (c == host || card.zone == kNoZone || state.is_leftover(c) || !(data(card.cid).type & (TYPE_LRIG | TYPE_ASSIST_LRIG))) return false;
  const PlayerId under_p = under_lrig_owner(c);
  if (card.host != kNoCard && under_p == kNoPlayer) return false;  // 루리그 아래가 아닌 붙은 카드·아래 카드는 안 된다
  if (!(location_of(host) & LOCATION_SZONE) || !state.cards.get(host).face_up || state.soul_of(host) != kNoCard) return false;
  state.attach(c, host);
  state.cards.get(c).soul = true;
  if (under_p != kNoPlayer) raise_under_left(c, under_p);
  Event ev;
  ev.code = EVENT_SOUL_ATTACHED;
  ev.cards = {host};
  ev.player = state.cards.get(host).controller;
  raise(ev);
  return true;
}

std::vector<EffectId> Duel::leave_guards(CardIdx c) {
  std::vector<EffectId> out;
  for (Effect* e : affecting(c, EFFECT_LEAVE_GUARD))
    if (e->handler != c || (e->type & EFFECT_TYPE_SINGLE)) out.push_back(e->id);  // SINGLE = 자기 자신의 대체(WXDi-P00-038)
  return out;
}

bool Duel::can_charm_guard(CardIdx c, uint32_t reason, EffectId re) {
  if (!effects.seen(EFFECT_CHARM_GUARD) || !(location_of(c) & LOCATION_SZONE) || state.charm_of(c) == kNoCard) return false;
  const Effect* src = effects.get(re);
  if (move_blocked(c, LOCATION_ENA, reason | REASON_BANISH, src ? effect_player(*src) : kNoPlayer) || !has_keyword(c, EFFECT_CHARM_GUARD)) return false;
  return !(src && (reason & REASON_EFFECT) && immune(c, *src));
}

void Duel::charm_trash(CardIdx c) {
  const CardIdx ch = state.charm_of(c);
  move_card(ch, state.zones.find(state.cards.get(ch).owner, ZoneKind::Trash), REASON_EFFECT, state.cards.get(c).controller);
}

void Duel::set_seed(CardIdx c, ZoneId z) {
  Zone& zone = state.zones.get(z);
  if (zone.kind != ZoneKind::Signi || zone.absent || zone.layer(kLayerSeed) == c) return;
  // 이미 있던 【シード】는 앞면으로 트래시에(용어집: シード)
  if (const CardIdx old = zone.layer(kLayerSeed); old != kNoCard)
    move_card(old, state.zones.find(state.cards.get(old).owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
  state.cards.get(c).prev_loc = location_of(c);
  state.set_face_down(c, z, kLayerSeed);
}

void Duel::set_magicbox(CardIdx c, ZoneId z) {
  Zone& zone = state.zones.get(z);
  if (zone.kind != ZoneKind::Signi || zone.absent || zone.layer(kLayerBox) == c) return;
  // 이미 있던 【マジックボックス】는 앞면으로 해서 트래시에 둔 뒤 설치한다(용어집: マジックボックス)
  if (const CardIdx old = zone.layer(kLayerBox); old != kNoCard) trash_magicbox(old, kNoPlayer);
  state.cards.get(c).prev_loc = location_of(c);
  state.set_face_down(c, z, kLayerBox);
}

// 3번 이후 뒷면 층(효과로 뒷면이 된 카드·오리카 층): 층마다 한 장, 이미 있던 것은 앞면으로 트래시(シード·マジックボックス와 같은 공통 룰).
// 놓이면 EVENT_FACEDOWN_SET(eg = 그 카드, ev = 층 번호)
bool Duel::set_layer(CardIdx c, ZoneId z, uint32_t layer) {
  Zone& zone = state.zones.get(z);
  if (layer <= kLayerBox || zone.kind != ZoneKind::Signi || zone.absent || zone.layer(layer) == c) return false;
  if (const CardIdx old = zone.layer(layer); old != kNoCard) {
    Card& o = state.cards.get(old);
    o.face_up = true;
    o.known_by = 0b11;
    msg_reveal(old, true);
    move_card(old, state.zones.find(o.owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
  }
  state.cards.get(c).prev_loc = location_of(c);
  state.set_face_down(c, z, layer);
  Event ev;
  ev.code = EVENT_FACEDOWN_SET;
  ev.cards = {c};
  ev.player = zone.owner;
  ev.value = static_cast<int32_t>(layer);
  raise(ev);
  return true;
}

// 3번 이후 뒷면 층의 카드를 그 자리에서 앞면으로(시그니면 그 존의 시그니가 된다. 장에 새로 나온 것이 아니라 【出】 없음).
// 존에 시그니가 있으면 못 한다. 시그니가 아니면 앞면으로 트래시. 앞면이 되면 EVENT_FACEDOWN_OPENED(ev = 층 번호)
bool Duel::open_layer(CardIdx c) {
  const uint32_t layer = state.layer_of(c);
  if (layer == State::kNoLayer || layer <= kLayerBox) return false;
  Card& card = state.cards.get(c);
  if (!state.zones.get(card.zone).cards.empty()) return false;
  if (!(data(card.cid).type & TYPE_SIGNI)) {
    card.face_up = true;
    card.known_by = 0b11;
    msg_reveal(c, true);
    move_card(c, state.zones.find(card.owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
    return true;
  }
  card.prev_loc = layer_loc(layer);
  state.bloom(c);
  Event ev;
  ev.code = EVENT_FACEDOWN_OPENED;
  ev.cards = {c};
  ev.player = card.controller;
  ev.value = static_cast<int32_t>(layer);
  raise(ev);
  return true;
}

bool Duel::trash_magicbox(CardIdx c, PlayerId rp) {
  if (!state.is_box(c)) return false;
  Card& card = state.cards.get(c);
  card.face_up = true;
  card.known_by = 0b11;
  msg_reveal(c, true);
  const PlayerId owner = card.owner;
  const bool ok = move_card(c, state.zones.find(owner, ZoneKind::Trash), rp == kNoPlayer ? REASON_RULE : REASON_EFFECT, rp);
  if (rp != kNoPlayer) {
    Event ev;
    ev.code = EVENT_MAGICBOX_OPENED;
    ev.cards = {c};
    ev.player = owner;
    ev.reason_player = rp;
    raise(ev);
  }
  return ok;
}

bool Duel::open_magicbox(CardIdx c) {
  if (!state.is_box(c)) return false;
  Card& card = state.cards.get(c);
  if (!state.zones.get(card.zone).cards.empty() || !(data(card.cid).type & TYPE_SIGNI)) return false;
  // 뒷면에서 앞면이 된 것이라 【出】은 발동하지 않는다(WX24-P3-018 FAQ 2)
  card.prev_loc = LOCATION_MAGICBOX;
  state.bloom(c);
  Event ev;
  ev.code = EVENT_MAGICBOX_OPENED;
  ev.cards = {c};
  ev.player = card.owner;
  ev.reason_player = card.owner;
  raise(ev);
  return true;
}

bool Duel::bloom(CardIdx c) {
  if (!state.is_seed(c)) return false;
  Card& card = state.cards.get(c);
  if (!state.zones.get(card.zone).cards.empty()) return false;
  if (!(data(card.cid).type & TYPE_SIGNI)) {  // 시그니가 아니면 앞면으로 하고 트래시에
    card.face_up = true;
    card.known_by = 0b11;
    msg_reveal(c, true);
    move_card(c, state.zones.find(card.owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
    return true;
  }
  card.prev_loc = LOCATION_SEED;
  state.bloom(c);
  Event ev;
  ev.code = EVENT_BLOOM;
  ev.cards = {c};
  ev.player = card.controller;
  raise(ev);
  return true;
}

// 「このシグニを裏向きにし、表向きにする」(WX25-CP1-060): 그 자리에서 다른 시그니가 된다. 받던 효과·파워 수정이 없어지고(FAQ 2),
// 장에 새로 나온 것이 아니라 【出】은 발동하지 않는다(WXDi-P01-040 FAQ 3). 뒷면인 동안 붙은 카드는 룰 처리로 트래시(용어집: 付けられているカード)
bool Duel::reface(CardIdx c) {
  const Card& card = state.cards.get(c);
  if (!card.face_up || card.zone == kNoZone || card.host != kNoCard || state.zones.get(card.zone).kind != ZoneKind::Signi) return false;
  state.turn_face_down(c);
  state.turn_face_up(c);
  return true;
}

void Duel::set_trap(CardIdx c, ZoneId z) {
  Zone& zone = state.zones.get(z);
  if (zone.kind != ZoneKind::Signi || zone.absent || zone.layer(kLayerTrap) == c) return;
  // 이미 있던 【トラップ】은 트래시로(용어집: トラップ)
  if (const CardIdx old = zone.layer(kLayerTrap); old != kNoCard)
    move_card(old, state.zones.find(state.cards.get(old).owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
  state.cards.get(c).prev_loc = location_of(c);
  state.set_face_down(c, z);
  Event ev;
  ev.code = EVENT_TRAP_SET;
  ev.cards = {c};
  ev.player = zone.owner;
  raise(ev);
}

EffectId Duel::trap_ability(CardIdx c, bool printed_only) {
  EffectId id = kNoEffect;
  const Cid text = text_of(c);
  // 인쇄된 것이 먼저. 얻은 것(「《トラップアイコン》「…」を得る」 WXEX2-66)은 인쇄된 것이 없을 때
  effects.for_each([&](Effect& e) {
    if (e.handler == c && e.printed && (e.type & EFFECT_TYPE_TRAP) && e.text_cid == text) id = e.id;
  });
  if (id == kNoEffect && !printed_only)
    effects.for_each([&](Effect& e) {
      if (id == kNoEffect && e.handler == c && e.granted && (e.type & EFFECT_TYPE_TRAP) && effect_live(e)) id = e.id;
    });
  return id;
}

EffectId Duel::gain_trap(CardIdx c, CardIdx src) {
  const EffectId want = trap_ability(src, true);
  if (want == kNoEffect) return kNoEffect;
  EffectId mark = effects.create();
  Effect& m = *effects.get(mark);
  m.type = EFFECT_TYPE_SINGLE;
  m.code = EFFECT_SUPPRESS + 1;  // 표식(어떤 효과도 아니다)
  run_initial_effect(c, text_of(src), mark);
  const ObjId oid = state.cards.get(c).oid;
  EffectId got = kNoEffect;
  effects.for_each([&](Effect& x) {
    if (x.copy_of != mark || x.handler != c) return;
    if (!(x.type & EFFECT_TYPE_TRAP) || got != kNoEffect) {
      delete_effect(x.id);
      return;
    }
    got = x.id;
    x.printed = false;
    x.granted = true;
    x.copy_of = kNoEffect;
    x.text_cid = 0;
    x.bind_oid = oid;
    x.timestamp = state.cards.tick();
  });
  return got;
}

Task<bool> Duel::fire_trap_of(CardIdx c, CardIdx src) {
  const EffectId id = gain_trap(c, src);
  if (id == kNoEffect) co_return false;
  Pending t;
  t.effect = id;
  t.handler = c;
  t.player = state.cards.get(c).controller;
  chain.push_back(ActCtx{t.effect, t.player, t.handler, {}, false});
  co_await run_lua(0, t, false);
  chain.pop_back();
  co_return true;
}

void Duel::open_trap(CardIdx c) {
  if (!state.is_set(c) || state.is_seed(c) || state.is_box(c)) return;
  Card& card = state.cards.get(c);
  card.face_up = true;
  card.known_by = 0b11;
  msg_reveal(c, true);
  const EffectId id = trap_ability(c);
  if (id == kNoEffect) {  // 《トラップアイコン》이 없으면 아무 일 없이 트래시로(WD23-034 FAQ 2)
    move_card(c, state.zones.find(card.owner, ZoneKind::Trash), REASON_RULE, kNoPlayer);
    return;
  }
  Pending t;
  t.effect = id;
  t.handler = c;
  t.player = card.owner;
  t.trap_card = c;
  pending_[card.owner].push_back(std::move(t));
}

// 「それの《トラップアイコン》を発動させる。（そのシグニは場に留まる）」(WXEX2-42)
bool Duel::fire_trap_icon(CardIdx c) {
  const EffectId id = trap_ability(c);
  if (id == kNoEffect || !(location_of(c) & (LOCATION_SZONE | LOCATION_CHECK))) return false;
  Pending t;
  t.effect = id;
  t.handler = c;
  t.player = state.cards.get(c).controller;
  t.trap_icon = true;
  pending_[t.player].push_back(std::move(t));
  return true;
}

bool Duel::can_put_all(const std::vector<CardIdx>& cards, PlayerId p) {
  // 내는 것이 없으면 늘 된다(리미트가 줄어 장의 시그니만으로 넘친 때도 「２枚まで」에서 0장은 고를 수 있다)
  if (cards.empty()) return true;
  const CardIdx center = center_lrig(p);
  if (center == kNoCard) return false;
  int32_t sum = 0;
  size_t empty = 0;
  for (ZoneId z : state.zones.zones_of(p, ZoneKind::Signi)) {
    if (state.zones.get(z).absent) continue;
    if (CardIdx o = occupant(z); o != kNoCard) sum += limit_cost_of(o);
    else if (state.zones.get(z).cards.empty()) ++empty;
  }
  for (CardIdx c : cards) {
    if (!(type_of(c) & TYPE_SIGNI) || level_of(c) > level_of(center) || has_keyword(c, EFFECT_CANNOT_PLAY) || has_rise(c) ||
        !limit_cond_ok(c, p))
      return false;
    sum += limit_cost_of(c);
  }
  return cards.size() <= empty && sum <= total_limit(p);
}

bool Duel::can_put_instead(CardIdx y, CardIdx x) {
  const ZoneId z = state.cards.get(x).zone;
  if (z == kNoZone || state.zones.get(z).kind != ZoneKind::Signi) return false;
  const PlayerId p = state.zones.get(z).owner;
  const CardIdx center = center_lrig(p);
  if (center == kNoCard || !(type_of(y) & TYPE_SIGNI) || has_rise(y) || level_of(y) > level_of(center) ||
      has_keyword(y, EFFECT_CANNOT_PLAY) || !limit_cond_ok(y, p) || zone_locked(y, z, p))
    return false;
  return play_limit_ok(y, z, p, {x});
}

bool Duel::is_drive(CardIdx c) {
  const PlayerId p = state.cards.get(c).controller;
  if (p > 1) return false;
  for (const auto& [s, oid] : players[p].rides) {
    if (state.cards.get(s).oid != oid || !(location_of(s) & LOCATION_SZONE)) continue;
    if (s == c || center_lrig(p) == c) return true;
  }
  return false;
}

void Duel::ride_on(PlayerId p, CardIdx c, bool add) {
  const CardIdx center = center_lrig(p);
  if (center == kNoCard || !(location_of(c) & LOCATION_SZONE)) return;
  const bool signi_was = is_drive(c), lrig_was = is_drive(center);
  if (add) {
    if (!signi_was) players[p].rides.push_back({c, state.cards.get(c).oid});
  } else {
    players[p].rides = {{c, state.cards.get(c).oid}};
  }
  Event ev;
  ev.code = EVENT_DRIVE;
  ev.player = p;
  // 이미 ドライブ状態였으면 「ドライブ状態になったとき」가 아니다(WDK01-012 FAQ 2)
  if (!signi_was) {
    ev.cards = {c};
    raise(ev);
  }
  if (!lrig_was) {
    ev.cards = {center};
    raise(ev);
  }
}

void Duel::gain_coin(PlayerId p, int32_t n) {
  if (n <= 0) return;
  // 「このゲームの間、あなたは《コインアイコン》を得られない」(WXDi-P07-006)
  if (player_affected(p, EFFECT_NO_COIN_GAIN)) return;
  const uint32_t before = players[p].coins;
  players[p].coins = std::min<uint32_t>(5, players[p].coins + static_cast<uint32_t>(n));
  msg_coin(p);
  if (players[p].coins > before) {
    players[p].coin_gained_game = true;
    Event ev;
    ev.code = EVENT_COIN_GAINED;
    ev.player = p;
    raise(ev);
  }
}

void Duel::gain_subscribers(PlayerId p, uint32_t n) {
  if (n == 0) return;
  players[p].subscribers += n;
  msg_subscribers(p);
}

void Duel::gain_barrier(PlayerId p, int kind, uint32_t n) {
  if (n == 0 || kind < 0 || kind > 2) return;
  players[p].barriers[kind] += n;
  msg_barrier(p);
}

void Duel::gain_bond(PlayerId p, Cid cid) {
  auto& b = players[p].bonds;
  if (std::find(b.begin(), b.end(), cid) != b.end()) return;
  b.push_back(cid);
  msg_bond(p, cid);
}

void Duel::lose_barrier(PlayerId p, int kind, uint32_t n) {
  if (kind < 0 || kind > 2) return;
  uint32_t& b = players[p].barriers[kind];
  if (n == 0 || b == 0) return;
  b -= std::min(b, n);
  msg_barrier(p);
}

bool Duel::pay_coin(PlayerId p, uint32_t n) {
  if (players[p].coins < n) return false;
  if (n == 0) return true;
  players[p].coins -= n;
  players[p].coins_paid_this_turn += n;
  msg_coin(p);
  // 「…《コインアイコン》を１枚以上支払ったとき」: 한 번에 낸 것은 1번(WXDi-P15-069 FAQ 1)
  Event ev;
  ev.code = EVENT_COIN_PAID;
  ev.player = p;
  ev.value = n;
  raise(ev);
  return true;
}

// 「このゲームの間、あなたは《コインアイコン》をスペルとシグニにしか支払えない」(WXDi-P15-008): 그 밖의 카드에는 코인이 없는 것으로 본다.
// 스펠의 ベット도 스펠에 내는 것(FAQ 2)
uint32_t Duel::coins_for(PlayerId p, CardIdx src) {
  const uint32_t have = players[p].coins;
  if (!have || !effects.seen(EFFECT_COIN_USE_LIMIT)) return have;
  const uint32_t t = src != kNoCard ? type_of(src) : 0;
  for (Effect* e : player_effects(p, EFFECT_COIN_USE_LIMIT))
    if (!(t & static_cast<uint32_t>(e->value))) return 0;
  return have;
}

bool Duel::place_gate(ZoneId z) {
  Zone& zone = state.zones.get(z);
  if (zone.gate || zone.absent) return false;
  zone.gate = true;
  msg_marker(z, 1);
  return true;
}

bool Duel::place_hastur(ZoneId z) {
  Zone& zone = state.zones.get(z);
  if (zone.absent || zone.kind != ZoneKind::Signi || zone.hastur == 255) return false;
  ++zone.hastur;
  msg_marker(z, 3);
  return true;
}

bool Duel::place_virus(ZoneId z) {
  Zone& zone = state.zones.get(z);
  if (zone.virus || zone.absent || zone.kind != ZoneKind::Signi) return false;
  zone.virus = true;
  msg_marker(z, 2);
  Event ev;
  ev.code = EVENT_VIRUS_PLACED;
  ev.player = zone.owner;
  ev.value = static_cast<int32_t>(z);
  raise(ev);
  return true;
}

bool Duel::remove_virus(ZoneId z, PlayerId by) {
  Zone& zone = state.zones.get(z);
  if (!zone.virus) return false;
  zone.virus = false;
  msg_marker(z, 2);
  Event ev;
  ev.code = EVENT_VIRUS_REMOVED;
  ev.player = zone.owner;
  ev.value = static_cast<int32_t>(z);
  ev.reason_player = by;
  raise(ev);
  return true;
}

// 감염 상태: 【ウィルス】가 있는 시그니 존에 있는 시그니. 존을 떠나거나 옮기면 아니다(용어집: 感染状態)
bool Duel::infected(CardIdx c) {
  const Card& card = state.cards.get(c);
  if (card.zone == kNoZone || card.host != kNoCard) return false;
  const Zone& z = state.zones.get(card.zone);
  return z.kind == ZoneKind::Signi && z.virus;
}

std::vector<CardIdx> Duel::exceed_cards(PlayerId p) {
  std::vector<CardIdx> out;
  for (ZoneId z : state.zones.in_group(p, ZG_LRIG)) {
    const ZoneKind k = state.zones.get(z).kind;
    if (k != ZoneKind::LrigCenter && k != ZoneKind::LrigAssist) continue;
    if (CardIdx c = occupant(z); c != kNoCard)
      for (CardIdx u : state.cards.get(c).under) out.push_back(u);
  }
  return out;
}

bool Duel::can_play_key(PlayerId p, CardIdx key) {
  const ZoneId kz = state.zones.find(p, ZoneKind::Key);
  if (kz == kNoZone || state.zones.get(kz).absent || !(type_of(key) & TYPE_KEY)) return false;
  const CardData& d = data(text_of(key));
  const uint32_t coin = has_keyword(key, EFFECT_COIN_COST_ZERO) ? 0 : d.cost_coin;
  return limit_cond_ok(key, p) && !has_keyword(key, EFFECT_CANNOT_PLAY) && coins_for(p, key) >= coin &&
         can_pay(p, d.cost_ena);
}

// 복제한 【起】의 원래 루리그가 아직 그곳(루리그 트래시 / 이 카드 아래)에 있는가
bool Duel::grant_source_ok(const Effect& x) {
  const Effect* src = effects.get(x.grant_src);
  const Effect* parent = effects.get(x.grant_parent);
  if (!src || !parent) return false;
  if (!(parent->target_self & LOCATION_LTRASH)) {
    const auto& u = state.cards.get(x.handler).under;
    return std::find(u.begin(), u.end(), src->handler) != u.end();
  }
  return (location_of(src->handler) & LOCATION_LTRASH) != 0;
}

void Duel::sync_grants() {
  // 부여 대상 함수가 다시 능력을 보면(「能力を持たないシグニ」 등) 여기로 돌아온다: 다시 들어오지 않는다
  if (in_sync_) return;
  in_sync_ = true;
  struct Done {
    bool& f;
    ~Done() { f = false; }
  } done{in_sync_};
  // 「ルリグトラッシュにあるルリグの【起】能力を持つ」(WX05-002 등): 루리그 트래시 루리그의 인쇄된 【起】를 복제한다
  // 「このカードの下にあるルリグの【起】能力を持つ」(WX12-001)도 같은 방법으로 한다.
  // 「このカードの下にある…の【常】と【自】と【起】の能力…を得る」(WX21-024)는 시그니가 아래 카드의 그 분류 능력을 복제한다
  if (effects.seen(EFFECT_GAIN_ABILITIES)) {
    std::vector<std::pair<EffectId, CardIdx>> holders;
    effects.for_each([&](Effect& e) {
      if (e.code == EFFECT_GAIN_ABILITIES && e.handler != kNoCard && effect_live(e) && (location_of(e.handler) & (e.range ? e.range : LOCATION_LRIG)) &&
          (!e.condition_ref || call_condition(e.condition_ref, e.id)))
        holders.emplace_back(e.id, e.handler);
    });
    // 원래 루리그가 루리그 트래시를 떠났거나 가진 쪽이 바뀌었으면 복제를 지운다
    std::vector<EffectId> stale;
    effects.for_each([&](Effect& x) {
      if (!x.grant_src || x.deleted) return;
      const Effect* src = effects.get(x.grant_src);
      const bool held = std::any_of(holders.begin(), holders.end(), [&](auto& h) { return h.first == x.grant_parent && h.second == x.handler; });
      if (!held || !src || src->deleted || !grant_source_ok(x)) stale.push_back(x.id);
    });
    for (EffectId id : stale) delete_effect(id);
    for (auto [pid, c] : holders) {
      const ObjId oid = state.cards.get(c).oid;
      const PlayerId p = state.cards.get(c).controller;
      std::vector<EffectId> srcs;
      // 가져오는 곳: SetTargetRange(LOCATION_LTRASH) = 자기 루리그 트래시, 그 밖(LOCATION_UNDER) = 이 카드 아래
      const bool under = !(effects.get(pid)->target_self & LOCATION_LTRASH);
      // 얻는 능력 분류(값 0이면 【起】)
      const uint32_t kinds = effects.get(pid)->value ? static_cast<uint32_t>(effects.get(pid)->value) : ABILITY_IGNITION;
      for (CardIdx l : under ? state.cards.get(c).under : state.zones.get(state.zones.find(p, ZoneKind::LrigTrash)).cards) {
        // SetTarget이 있으면 그 카드만(「ルリグの」, 「カード名に《ピルルク》を含むルリグ」 WXEX2-12)
        if (const Effect* pe = effects.get(pid); pe->target_ref && !call_filter(pe->target_ref, pe->id, l)) continue;
        // 얻는 쪽이 속성 플래그를 가졌으면 그 속성의 능력만(「…の【常】の【英知】能力を得る」 WX19-027)
        const uint32_t prop = effects.get(pid)->property & (EFFECT_FLAG_EICHI | EFFECT_FLAG_LAYER);
        effects.for_each([&](Effect& e) {
          if (e.handler == l && e.printed && (ability_type_of(e) & kinds) && (!prop || (e.property & prop))) srcs.push_back(e.id);
        });
      }
      for (EffectId sid : srcs) {
        bool have = false;
        effects.for_each([&](Effect& x) { have |= x.grant_parent == pid && x.grant_src == sid && x.handler == c && x.bind_oid == oid; });
        if (have) continue;
        const Effect tmpl = *effects.get(sid);
        const EffectId id = effects.create();
        Effect& n = *effects.get(id);
        n = tmpl;
        n.id = id;
        n.registered = n.deleted = n.printed = false;
        n.grant_parent = pid;
        n.grant_src = sid;
        n.count_used = 0;
        n.count_oid = kNoObj;
        grant_effect(id, c);
      }
    }
  }
  std::vector<EffectId> parents;
  effects.for_each([&](Effect& e) {
    if (e.code == EFFECT_GRANT && (e.type & (EFFECT_TYPE_FIELD | EFFECT_TYPE_SINGLE)) && e.label_effect && effect_live(e))
      parents.push_back(e.id);
  });
  for (EffectId pid : parents) {
    Effect& pe = *effects.get(pid);
    const PlayerId ctrl = pe.handler != kNoCard ? state.cards.get(pe.handler).controller : pe.owner_player;
    // SINGLE이면 자기 자신이 얻는다(「このシグニは…を得る」)
    const std::vector<CardIdx> cands = (pe.type & EFFECT_TYPE_SINGLE)
                                           ? std::vector<CardIdx>(pe.handler != kNoCard ? 1 : 0, pe.handler)
                                           : cards_in(ctrl, pe.target_self, pe.target_opp);
    for (CardIdx c : cands) {
      if (!affects(*effects.get(pid), c)) continue;
      const ObjId oid = state.cards.get(c).oid;
      bool have = false;
      effects.for_each([&](Effect& x) { have |= x.grant_parent == pid && x.handler == c && x.bind_oid == oid; });
      if (have) continue;
      const Effect tmpl = *effects.get(effects.get(pid)->label_effect);
      const EffectId id = effects.create();
      Effect& n = *effects.get(id);
      n = tmpl;
      n.id = id;
      n.registered = n.deleted = n.printed = false;
      n.grant_parent = pid;
      n.count_used = 0;
      n.count_oid = kNoObj;
      grant_effect(id, c);
    }
  }
}

int32_t Duel::hand_limit(PlayerId p) {
  int32_t v = 6;
  effects.for_each([&](Effect& e) {
    if (e.code != EFFECT_UPDATE_HAND_LIMIT || !(e.type & EFFECT_TYPE_FIELD) || !effect_live(e)) return;
    PlayerId ctrl = e.owner_player;
    if (e.handler != kNoCard) {
      if (e.is_ability() ? !ability_active(e) : (e.range && !(location_of(e.handler) & e.range))) return;
      ctrl = state.cards.get(e.handler).controller;
    }
    if (effect_suppressed(e) || (e.condition_ref && !call_condition(e.condition_ref, e.id))) return;
    if ((p == ctrl && e.target_self) || (p != ctrl && e.target_opp)) v += e.value;
  });
  return v;
}

bool Duel::count_ok(Effect& e) {
  if (!e.count_limit) return true;
  if (!e.count_game && e.handler != kNoCard && state.cards.get(e.handler).oid != e.count_oid) return true;
  uint32_t limit = e.count_limit;
  // 「コイン技の《ゲーム１回》を《ゲーム２回》にし」(SPK06-01)
  if (e.count_game && limit == 1 && (e.property & EFFECT_FLAG_COIN_TECH) && e.handler != kNoCard && effects.seen(EFFECT_COIN_TECH_TWICE))
    for (Effect* t : player_effects(state.cards.get(e.handler).controller, EFFECT_COIN_TECH_TWICE))
      if (!t->target_ref || call_filter(t->target_ref, t->id, e.handler)) {
        limit = 2;
        break;
      }
  return e.count_used < limit;
}

uint32_t Duel::coin_tech_cost(PlayerId p, const Effect& e) {
  uint32_t n = e.coin_cost;
  if ((e.property & EFFECT_FLAG_COIN_TECH) && effects.seen(EFFECT_COIN_TECH_COST_DOWN))
    for (Effect* d : player_effects(p, EFFECT_COIN_TECH_COST_DOWN)) n -= std::min<uint32_t>(n, static_cast<uint32_t>(std::max(0, d->value)));
  return n;
}

void Duel::used_coin_tech(PlayerId p, const Effect& e) {
  if (!(e.property & EFFECT_FLAG_COIN_TECH) || !effects.seen(EFFECT_COIN_TECH_COST_DOWN)) return;
  for (Effect* d : player_effects(p, EFFECT_COIN_TECH_COST_DOWN)) delete_effect(d->id);  // 「次に」: 한 번
}

void Duel::count_use(Effect& e) {
  if (!e.count_limit) return;
  const ObjId oid = e.handler != kNoCard ? state.cards.get(e.handler).oid : kNoObj;
  if (!e.count_game && oid != e.count_oid) e.count_used = 0;
  e.count_oid = oid;
  ++e.count_used;
}

uint32_t Duel::location_of(CardIdx c) const {
  const Card& card = state.cards.get(c);
  if (card.host != kNoCard) {
    if (card.acce) return LOCATION_ACCE;
    if (card.soul) return LOCATION_SOUL;
    const auto& u = state.cards.get(card.host).under;
    return std::find(u.begin(), u.end(), c) != u.end() ? static_cast<uint32_t>(LOCATION_UNDER) : 0;
  }
  if (card.zone == kNoZone || state.is_leftover(c)) return 0;
  if (const uint32_t l = state.layer_of(c); l != State::kNoLayer) return layer_loc(l);
  return loc_bit(state.zones.get(card.zone).kind);
}

// ── 등록 ──

void Duel::register_effect(EffectId id, CardIdx handler) {
  Effect& e = *effects.get(id);
  Card& card = state.cards.get(handler);
  // 효과로 거는 파워 변경(인쇄된 능력이 아닌 것): 등록 전후 파워로 EVENT_POWER_DOWN·EVENT_POWER_ZERO
  const bool power = handler != init_card_ &&
                     (e.code == EFFECT_UPDATE_POWER || e.code == EFFECT_SET_POWER || e.code == EFFECT_SET_BASE_POWER);
  if (power) check_power();
  e.handler = handler;
  e.registered = true;
  effects.mark(e.code);
  if (handler == init_card_) {
    e.printed = true;
    e.text_cid = init_text_;
    e.copy_of = init_copy_;
  } else {
    e.bind_oid = card.oid;
    e.timestamp = state.cards.tick();
    note_maker(e);
    if (power && e.code == EFFECT_UPDATE_POWER && !e.value_ref && e.value < 0) e.value *= double_minus(handler);
  }
  if (e.owner_player == kNoPlayer) e.owner_player = card.controller;
  if (power) check_power(e.owner_player);
}

void Duel::note_down(CardIdx c) {
  Event ev;
  ev.code = EVENT_BECAME_DOWN;
  ev.cards = {c};
  ev.player = state.cards.get(c).controller;
  raise(ev);
}

// 「…のパワーが－される場合、代わりに２倍－される」: 지금 처리 중인 효과가 c(시그니)에 거는 마이너스를 2배로 하는가.
// 카드에 걸린 것(WX22-023·WXK08-049)은 출처를 가리지 않고, 플레이어에 걸린 것은 그 플레이어의 시그니가 상대 시그니에 거는 것(WX04-038)
// 돌려주는 값은 배수(1 = 그대로). 카드에 걸린 것의 값 3은 3배, label 1은 그 효과를 건 플레이어의 효과만(「あなたの効果によって…代わりに３倍」 WX25-P2-103).
// 출처 시그니에 건 label 2는 그 시그니의 효과가 상대 시그니에 거는 것(「それの効果によって対戦相手のシグニのパワーが－される場合」 WX25-CP1-089).
// 따로 걸린 것은 겹친다(곱한다. 2배 둘이면 4배, WX25-CP1-070 FAQ 1)
int32_t Duel::double_minus(CardIdx c) {
  if (!effects.seen(EFFECT_DOUBLE_MINUS) || !(type_of(c) & TYPE_SIGNI) || !(location_of(c) & LOCATION_SZONE)) return 1;
  int32_t mult = 1;
  const PlayerId by = chain.empty() ? kNoPlayer : chain.back().player;
  for (Effect* e : affecting(c, EFFECT_DOUBLE_MINUS)) {
    if (e->label == 2 || (e->label == 1 && (by >= 2 || by != e->owner_player))) continue;
    mult *= e->value == 3 ? 3 : 2;
  }
  const Effect* re = chain.empty() ? nullptr : effects.get(chain.back().effect);
  if (!re) return mult;
  // value 1 = 「あなたの効果によって」: 시그니가 아닌 효과(루리그·스펠·피스)도(WXDi-P16-007)
  const PlayerId owner = chain.back().player;
  bool player_double = false;
  if (owner < 2 && owner != state.cards.get(c).controller)
    for (Effect* e : player_effects(owner, EFFECT_DOUBLE_MINUS))
      player_double |= e->value == 1;
  const CardIdx src = (re->type & kActionTypes) || re->printed ? re->handler : re->owner_card;
  if (src != kNoCard && (type_of(src) & TYPE_SIGNI)) {
    const PlayerId p = state.cards.get(src).controller;
    if (p != state.cards.get(c).controller) {
      player_double |= player_affected(p, EFFECT_DOUBLE_MINUS);
      for (Effect* e : affecting(src, EFFECT_DOUBLE_MINUS))
        if (e->label == 2) mult *= 2;
    }
  }
  return player_double ? mult * 2 : mult;
}

void Duel::note_maker(Effect& e) {
  if (chain.empty()) return;
  e.made_by = chain.back().effect;
  e.made_turn = turn_count;
  e.made_desc = desc_of(e.made_by);
  // 카드 하나에 거는 효과(SINGLE)는 존이 아니라 그 카드의 것이다
  if (e.type & EFFECT_TYPE_FIELD) e.zone_tags = chain.back().zone_picks;
}

void Duel::grant_effect(EffectId id, CardIdx handler) {
  Effect& e = *effects.get(id);
  Card& card = state.cards.get(handler);
  e.handler = handler;
  e.registered = true;
  effects.mark(e.code);
  e.granted = true;
  e.bind_oid = card.oid;
  e.timestamp = state.cards.tick();
  note_maker(e);
  if (e.owner_player == kNoPlayer) e.owner_player = card.controller;
}

void Duel::check_power(PlayerId by) {
  // 존 순서대로 본다(이벤트 순서가 늘 같게)
  std::vector<std::pair<ObjId, int32_t>> seen;
  for (PlayerId p : {PlayerId{0}, PlayerId{1}})
    for (ZoneId z : state.zones.zones_of(p, ZoneKind::Signi))
      if (CardIdx c = occupant(z); c != kNoCard && (type_of(c) & TYPE_SIGNI)) seen.push_back({state.cards.get(c).oid, power_of(c)});
  std::unordered_map<ObjId, int32_t> now(seen.begin(), seen.end());
  for (const auto& [oid, pw] : seen) {
    auto it = last_power_.find(oid);
    if (it == last_power_.end()) continue;  // 막 나온 시그니는 비교하지 않는다
    Card* card = state.cards.by_oid(oid);
    if (!card) continue;
    if (by != kNoPlayer && pw < it->second) {
      Event ev;
      ev.code = EVENT_POWER_DOWN;
      ev.cards = {card->idx};
      ev.player = card->controller;
      ev.value = it->second - pw;
      ev.reason = REASON_EFFECT;
      ev.reason_player = by;
      raise(ev);
    }
    if (it->second > 0 && pw <= 0) {
      Event ev;
      ev.code = EVENT_POWER_ZERO;
      ev.cards = {card->idx};
      ev.player = card->controller;
      raise(ev);
    }
  }
  last_power_ = std::move(now);
}

void Duel::register_player_effect(EffectId id, PlayerId p) {
  Effect& e = *effects.get(id);
  const bool power = e.code == EFFECT_UPDATE_POWER || e.code == EFFECT_SET_POWER || e.code == EFFECT_SET_BASE_POWER;
  if (power) check_power();  // 등록 직전 값을 기억한다
  e.handler = kNoCard;
  e.registered = true;
  effects.mark(e.code);
  e.timestamp = state.cards.tick();
  note_maker(e);
  if (e.owner_player == kNoPlayer) e.owner_player = p;
  if (power) check_power(e.owner_player);
}

void Duel::delete_effect(EffectId id) {
  Effect* e = effects.get(id);
  if (!e || e->deleted) return;
  e->deleted = true;
  // Lua 참조는 남겨 둔다. 이미 트리거해서 대기 중인 능력은 지워진 뒤에도 처리된다.
  // 복사로 생긴 인쇄 효과는 복사와 함께 사라진다
  effects.for_each([&](Effect& x) {
    if (x.copy_of == id) delete_effect(x.id);
  });
}

bool Duel::effect_live(const Effect& e) const {
  if (!e.registered || e.deleted) return false;
  if (e.copy_of != kNoEffect) {
    const Effect* cp = effects.get(e.copy_of);
    if (!cp || !effect_live(*cp)) return false;
  }
  if (!e.printed && e.handler != kNoCard) return state.cards.get(e.handler).oid == e.bind_oid;
  return true;
}

std::vector<std::pair<uint32_t, Cid>> Duel::zone_effects(int32_t zone) {
  std::vector<std::pair<uint32_t, Cid>> out;
  effects.for_each([&](Effect& e) {
    if (zone < 0 || zone >= 64 || !(e.zone_tags >> zone & 1) || !effect_live(e)) return;
    const std::pair<uint32_t, Cid> g{e.made_desc, e.owner_card != kNoCard ? state.cards.get(e.owner_card).cid : 0};
    if (std::find(out.begin(), out.end(), g) == out.end()) out.push_back(g);
  });
  return out;
}

// ── 조작 ──

EffectId Duel::become_copy(CardIdx c, Cid cid, PlayerId by, uint32_t reset) {
  // 이번 턴에 쓴 《ターン１回》 능력(설명 번호로 같은 능력을 찾는다). 같은 카드가 되어 같은 능력이 다시 붙어도 횟수는 이어진다
  // (사용자 결정 2026-12-07: WXDi-P07-041이 자기 자신과 같은 카드가 되어 【起】를 끝없이 쓰던 것)
  const ObjId oid = state.cards.get(c).oid;
  std::map<uint32_t, uint32_t> used;
  effects.for_each([&](Effect& e) {
    if (e.handler == c && e.count_limit && e.desc && e.count_used && (e.count_game || e.count_oid == oid))
      used[e.desc] = std::max(used[e.desc], e.count_used);
  });
  // 제거: 그 객체에 걸린 고정 효과(수정·얻은 능력·이전 복사). 상태 플래그는 남는다(FAQ 8)
  effects.for_each([&](Effect& e) {
    if (e.handler == c && !e.printed && (e.type & EFFECT_TYPE_SINGLE) && effect_live(e))
      delete_effect(e.id);
  });
  EffectId id = effects.create();
  Effect& e = *effects.get(id);
  e.type = EFFECT_TYPE_SINGLE;
  e.code = EFFECT_COPY;
  e.value = static_cast<int32_t>(cid);  // 처리 시점 값으로 고정(FAQ 16)
  e.owner_player = by;
  e.reset = reset;
  register_effect(id, c);
  run_initial_effect(c, cid, id);
  if (!used.empty())
    effects.for_each([&](Effect& x) {
      if (x.copy_of != id || x.handler != c || !x.count_limit) return;
      const auto it = used.find(x.desc);
      if (it == used.end()) return;
      x.count_used = it->second;
      x.count_oid = oid;
    });
  return id;
}

// 「裏返す」(양면 카드). 2024-04-27 룰 변경(rule_240419)부터 앞면이 받던 효과는 뒷면이 이어받지 않는다:
// 이 카드에 걸린 효과(인쇄된 능력·얻은 능력·수정)를 모두 지우고 뒷면의 인쇄된 능력을 새로 등록한다.
// 「～まで」로 이미 끝난 효과는 이 카드에 걸린 것이 아니면 남는다. 자리·밑의 카드·상태는 그대로(같은 핸들. 화면은 UPDATE가 cid를 고친다)
bool Duel::flip(CardIdx c, Cid to, PlayerId by) {
  Card& card = state.cards.get(c);
  if (to == 0 || card.cid == to) return false;
  const Cid from = card.cid;
  effects.for_each([&](Effect& e) {
    if (e.handler == c && e.registered && !e.deleted) delete_effect(e.id);
  });
  if (!card.front) card.front = from;
  if (to == card.front) card.front = 0;
  card.cid = to;
  card.print = 1;
  run_initial_effect(c, to, kNoEffect);
  Event ev;
  ev.code = EVENT_FLIPPED;
  ev.cards = {c};
  ev.player = card.controller;
  ev.value = from;
  ev.reason_player = by;
  raise(ev);
  return true;
}

// 「…の【常】【自】【起】能力を得る」(PR-K065B): cid의 스크립트를 이 카드에서 돌려 얻은 능력으로 바꾼다(라이프 버스트는 뺀다)
void Duel::gain_abilities(CardIdx c, Cid cid) {
  EffectId mark = effects.create();
  Effect& m = *effects.get(mark);
  m.type = EFFECT_TYPE_SINGLE;
  m.code = EFFECT_SUPPRESS + 1;  // 표식(어떤 효과도 아니다)
  run_initial_effect(c, cid, mark);
  const ObjId oid = state.cards.get(c).oid;
  effects.for_each([&](Effect& x) {
    if (x.copy_of != mark || x.handler != c) return;
    if (x.type & EFFECT_TYPE_LIFEBURST) {
      delete_effect(x.id);
      return;
    }
    x.printed = false;
    x.granted = true;
    x.copy_of = kNoEffect;
    x.text_cid = 0;
    x.bind_oid = oid;
    x.timestamp = state.cards.tick();
  });
}

void Duel::gain_layer(CardIdx c, CardIdx src, uint32_t index, uint32_t reset) {
  EffectId mark = effects.create();
  Effect& m = *effects.get(mark);
  m.type = EFFECT_TYPE_SINGLE;
  m.code = EFFECT_SUPPRESS + 1;  // 표식(어떤 효과도 아니다)
  run_initial_effect(c, text_of(src), mark);
  const ObjId oid = state.cards.get(c).oid;
  effects.for_each([&](Effect& x) {
    if (x.copy_of != mark || x.handler != c) return;
    if (!(x.property & EFFECT_FLAG_LAYER) || (index && layer_index(x.property) != index)) {
      delete_effect(x.id);
      return;
    }
    x.printed = false;
    x.granted = true;
    x.copy_of = kNoEffect;
    x.text_cid = 0;
    x.bind_oid = oid;
    x.reset = reset;
    x.timestamp = state.cards.tick();
  });
}

EffectId Duel::suppress_effect(EffectId target, PlayerId by, uint32_t reset) {
  const Effect* t = effects.get(target);
  if (!t) return kNoEffect;
  const ObjId oid = t->handler != kNoCard ? state.cards.get(t->handler).oid : kNoObj;
  EffectId id = effects.create();
  Effect& s = *effects.get(id);
  s.type = EFFECT_TYPE_FIELD;
  s.code = EFFECT_SUPPRESS;
  s.owner_player = by;
  s.reset = reset;
  s.snapshot.push_back({target, oid});
  register_player_effect(id, by);
  return id;
}

// 「このターンの前のターンに発動したコイン技を無効にする」(WX16-002): 그 턴에 コイン技가 처리되며 만든 효과·얻게 한 능력을 모두 멈춘다.
// 이미 일어난 일은 그대로다(FAQ 4)
EffectId Duel::suppress_coin_techs(uint32_t turn, PlayerId by, uint32_t reset) {
  EffectId id = effects.create();
  Effect& s = *effects.get(id);
  s.type = EFFECT_TYPE_FIELD;
  s.code = EFFECT_SUPPRESS;
  s.owner_player = by;
  s.reset = reset;
  effects.for_each([&](Effect& e) {
    const Effect* m = effects.get(e.made_by);
    if (m && e.made_turn == turn && (m->property & EFFECT_FLAG_COIN_TECH) && effect_live(e)) s.snapshot.push_back({e.id, kNoObj});
  });
  register_player_effect(id, by);
  return id;
}

EffectId Duel::suppress_opponent_effects(PlayerId by, uint32_t reset) {
  const PlayerId opp = opponent(by);
  EffectId id = effects.create();
  Effect& s = *effects.get(id);
  s.type = EFFECT_TYPE_FIELD;
  s.code = EFFECT_SUPPRESS;
  s.owner_player = by;
  s.reset = reset;
  effects.for_each([&](Effect& e) {
    if (!effect_live(e)) return;
    if (e.printed) {
      // 공개 영역에 있는 카드의 트리거가 아닌 【常】만(FAQ 5-1, 25·26)
      if (!e.is_continuous() || e.handler == kNoCard) return;
      const Card& h = state.cards.get(e.handler);
      if (h.controller != opp || h.zone == kNoZone || !h.face_up) return;
      if (state.zones.get(h.zone).vis != ZoneVis::Public) return;
      s.snapshot.push_back({e.id, h.oid});
    } else if (e.owner_player == opp) {
      // 이미 쓰인 효과와 그것이 만든 지속 효과·트리거(FAQ 5-2·3, 19)
      s.snapshot.push_back({e.id, kNoObj});
    }
  });
  register_player_effect(id, by);
  return id;
}

void Duel::reset_attack() {
  attacking = kNoCard;
  attack_all_guarded = false;
  attack_damaged = false;
  effects.for_each([&](Effect& e) {
    if (effect_live(e) && (e.reset & RESET_ATTACK)) delete_effect(e.id);
  });
}

void Duel::reset_phase(uint32_t phase_bit) {
  if (phase_bit == PHASE_END) players[0].rides.clear(), players[1].rides.clear();  // 「ターン終了時まで…乗る」
  effects.for_each([&](Effect& e) {
    if (!effect_live(e)) {
      if (!e.printed) delete_effect(e.id);  // 끊긴 생성 효과 정리
      return;
    }
    if ((e.reset & RESET_PHASE) && (e.reset & phase_bit)) {
      if (e.reset_count <= 1)
        delete_effect(e.id);
      else
        --e.reset_count;
    }
  });
}

}  // namespace wx
