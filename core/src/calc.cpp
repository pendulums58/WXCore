// 카드 값 계산. 값은 저장하지 않고 레이어 순서대로 매번 다시 계산한다.
// 레이어: 1 정체·복사 → 2 특성 → 3 능력 → 4 파워 설정 → 5 파워 수정.
// 같은 레이어 안에서는 타임스탬프 순서.
#include <algorithm>
#include <initializer_list>

#include "duel.h"

namespace wx {

// 같은 카드의 같은 값을 계산하는 도중 다시 들어오면(서로 참조) 기본값을 쓴다.
struct Duel::Guard {
  Duel& d;
  uint64_t key;
  bool active;
  Guard(Duel& duel, CardIdx c, Calc k)
      : d(duel), key((static_cast<uint64_t>(c) << 8) | static_cast<uint64_t>(k)) {
    active = d.computing_.insert(key).second;
  }
  ~Guard() {
    if (active) d.computing_.erase(key);
  }
};

bool Duel::computing(CardIdx c, Calc k) const {
  return computing_.count((static_cast<uint64_t>(c) << 8) | static_cast<uint64_t>(k)) != 0;
}

uint64_t Duel::time_of(const Effect& e) const {
  if (!e.printed) return e.timestamp;
  uint64_t t = e.handler != kNoCard ? state.cards.get(e.handler).obj_time : 0;
  if (e.copy_of != kNoEffect) t = std::max(t, effects.get(e.copy_of)->timestamp);
  return t;
}

int32_t Duel::eval_value(Effect& e, CardIdx c) {
  return e.value_ref ? call_value(e.value_ref, e.id, c) : e.value;
}

bool Duel::effect_suppressed(const Effect& e) {
  // 억제 효과의 스냅샷은 그보다 먼저 있던 효과만 담으므로 재귀는 끝난다
  bool found = false;
  if (!effects.seen(EFFECT_SUPPRESS)) return false;
  effects.for_each([&](Effect& s) {
    if (found || s.code != EFFECT_SUPPRESS || &s == &e || !effect_live(s)) return;
    for (auto [id, oid] : s.snapshot) {
      if (id != e.id) continue;
      if (oid != kNoObj && (e.handler == kNoCard || state.cards.get(e.handler).oid != oid)) continue;
      if (!effect_suppressed(s)) found = true;
      break;
    }
  });
  return found;
}

// 그 카드의 이 분류 능력이 막혀 있는가. 막는 효과 자신을 판정하는 중이면 막히지 않은 것으로 본다
bool Duel::ability_disabled(const Effect& e) {
  if (!effects.seen(EFFECT_DISABLE_ABILITY) || e.handler == kNoCard) return false;
  const uint32_t kind = ability_type_of(e);
  if (!kind) return false;
  Guard g(*this, e.handler, Calc::Disabled);
  if (!g.active) return false;
  for (Effect* d : affecting(e.handler, EFFECT_DISABLE_ABILITY))
    if (static_cast<uint32_t>(eval_value(*d, e.handler)) & kind) return true;
  return false;
}

bool Duel::ability_active(Effect& e) {
  // 범위 검사가 먼저다. 영역 밖 카드끼리 봉쇄 판정이 서로 재귀하지 않게(WX14-023 미러)
  if (e.handler == kNoCard) return false;
  if (e.range && !(location_of(e.handler) & e.range)) return false;
  if (ability_disabled(e)) return false;
  if (e.printed) {
    auto [text, copy] = text_source(e.handler);
    if (e.text_cid != text || e.copy_of != copy) return false;
  }
  return has_ability(e);
}

// 그 카드가 이 능력을 지금 가졌는가 = abilities_of(handler)에 e가 있는가. 목록을 다 만들지 않고 이 능력에 걸리는 것만 본다:
// 능력을 서로 주는 카드(WXEX1-31 シェムハザ)가 여럿이면 서로의 획득 능력을 되물어 계산이 장수의 계승으로 늘었다
bool Duel::has_ability(Effect& e) {
  const CardIdx c = e.handler;
  // 능력 목록을 계산하는 중이면 가진 것으로 본다
  Guard g(*this, c, Calc::Abilities);
  if (!g.active) return true;
  if (!effect_live(e)) return false;
  if (!e.printed && (!e.granted || !grant_holds(c, e))) return false;
  for (const auto& [t, keep] : ability_losses(c))
    if (keep != e.id && (e.printed || t >= time_of(e))) return false;
  return true;
}

// 얻은 능력 e가 지금 c에 주어져 있는가(상실은 따로)
bool Duel::grant_holds(CardIdx c, Effect& e) {
  if (!effect_live(e) || effect_suppressed(e)) return false;
  // 부여한 쪽(만든 카드)의 효과를 받지 않으면 얻지 않는다
  if (!e.grant_parent && e.owner_card != c) {
    Effect from = e;
    from.type = EFFECT_TYPE_SINGLE;
    if (immune(c, from)) return false;
  }
  // EFFECT_GRANT의 복제는 부여가 지금도 이 카드에 걸려 있을 때만(동적)
  if (e.grant_parent) {
    Effect* parent = effects.get(e.grant_parent);
    if (!parent || !affects(*parent, c)) return false;
    // 루리그 트래시에서 복제한 【起】는 원래 루리그가 아직 루리그 트래시에 있을 때만
    if (e.grant_src && !grant_source_ok(e)) return false;
  }
  return !gain_blocked(c, e);
}

// c에 걸린 「能力を失う」: (시각, 남기는 능력). 남기는 것이 없으면 kNoEffect = 전부 상실
std::vector<std::pair<uint64_t, EffectId>> Duel::ability_losses(CardIdx c) {
  std::vector<std::pair<uint64_t, EffectId>> out;
  const std::vector<Effect*> loses = affecting(c, EFFECT_LOSE_ABILITY);
  if (loses.empty()) return out;
  // 「能力を失わない」: 막는 쪽이 있으면 그 상실은 없다(value 1이면 상대 효과로 잃는 것만)
  const std::vector<Effect*> keep = affecting(c, EFFECT_NO_LOSE_ABILITY);
  const PlayerId ctrl = state.cards.get(c).controller;
  for (Effect* e : loses)
    if (std::none_of(keep.begin(), keep.end(), [&](Effect* k) { return k->value != 1 || e->owner_player != ctrl; }))
      out.push_back({time_of(*e), e->value == 1 ? e->made_by : kNoEffect});
  return out;
}

namespace {
// 「効果を受けない」가 막는 지속 효과: 파워나 텍스트를 바꾸는 것, 색 등(용어집: 効果を受けない 1·3)
bool immune_code(uint32_t code) {
  return (code >= EFFECT_COPY && code < EFFECT_SUPPRESS) || code == EFFECT_GRANT;
}
}  // namespace

bool Duel::immune(CardIdx c, const Effect& src) { return immune_by(c, src, EFFECT_IMMUNE); }
bool Duel::no_up_by_effect(CardIdx c) {
  if (!effects.seen(EFFECT_NO_UP)) return false;
  for (Effect* e : affecting(c, EFFECT_NO_UP))
    if (eval_value(*e, c) != 1) return true;
  return false;
}

uint32_t Duel::timing_of(CardIdx c) {
  uint32_t t = data(text_of(c)).timing;
  if (effects.seen(EFFECT_ADD_TIMING))
    for (Effect* e : affecting(c, EFFECT_ADD_TIMING)) t |= static_cast<uint32_t>(eval_value(*e, c));
  return t;
}

bool Duel::banish_immune(CardIdx c, const Effect& src) { return immune_by(c, src, EFFECT_BANISH_IMMUNE); }

// 효과의 출처 카드와 라이프 버스트 여부(면역·【シャドウ（…）】 함수에 넘긴다)
bool Duel::effect_source(const Effect& src, CardIdx& from, bool& burst) {
  // 능력은 그것을 가진 카드, 능력이 만든 지속 효과는 만든 카드가 출처
  const bool own = (src.type & kActionTypes) || src.printed;
  // 플레이어가 얻은 능력(핸들러 없는 【起】·【自】)은 카드가 아니다. 색이 없어 【シャドウ（赤）】 등에 맞지 않는다(WX25-P2-003 FAQ 3)
  if (own && src.handler == kNoCard && (src.type & (EFFECT_TYPE_IGNITION | EFFECT_TYPE_TRIGGER_F | EFFECT_TYPE_TRIGGER_O))) return false;
  from = own && src.handler != kNoCard ? src.handler : src.owner_card;
  if (!chain.empty() && chain.back().effect == src.id && chain.back().as_card != kNoCard) from = chain.back().as_card;
  if (from == kNoCard) return false;
  // 라이프 버스트(또는 그것이 처리 중에 만든 효과)인가: 「ライフバーストの効果を受けない」(WX11-027)
  burst = (src.type & EFFECT_TYPE_LIFEBURST) != 0;
  if (!burst && !chain.empty())
    if (const Effect* top = effects.get(chain.back().effect)) burst = (top->type & EFFECT_TYPE_LIFEBURST) && top->handler == from;
  return true;
}

// 그 효과를 쓰는 플레이어: 처리 중인 효과면 처리하는 플레이어(다른 플레이어의 라이프 버스트를 발동시킨 경우 그 플레이어,
// WXEX1-11 FAQ 「起動能力を使用したプレイヤーがライフバーストを発動させます」), 아니면 효과 주인
PlayerId Duel::effect_player(const Effect& src) const {
  if (!chain.empty() && chain.back().effect == src.id && chain.back().player <= 1) return chain.back().player;
  return src.owner_player;
}

bool Duel::immune_by(CardIdx c, const Effect& src, uint32_t code) {
  if (!effects.seen(code) || !(location_of(c) & (LOCATION_SZONE | LOCATION_LRIG))) return false;
  std::vector<Effect*> list = affecting(c, code);
  if (list.empty()) return false;
  CardIdx from;
  bool burst;
  if (!effect_source(src, from, burst)) return false;
  for (Effect* e : list)
    if (e->value_ref && call_immune(e->value_ref, e->id, from, effect_player(src), burst)) return true;
  return false;
}

// 【シャドウ】: sel이 지금 처리 중인 효과로 c를 대상으로 할 수 없는가. 값이 함수면 「【シャドウ（…）】」(출처가 맞을 때만)
bool Duel::shadowed(CardIdx c, PlayerId sel) {
  if (!(location_of(c) & LOCATION_FIELD) || state.cards.get(c).controller == sel || !has_keyword(c, EFFECT_SHADOW)) return false;
  std::vector<Effect*> list = affecting(c, EFFECT_SHADOW);
  const Effect* src = chain.empty() ? nullptr : effects.get(chain.back().effect);
  CardIdx from = kNoCard;
  bool burst = false;
  const bool known = src && effect_source(*src, from, burst);
  for (Effect* e : list) {
    if (!e->value_ref) return true;
    if (known && call_immune(e->value_ref, e->id, from, effect_player(*src), burst)) return true;
  }
  return list.empty();
}

// 【ランサー】·【Ｓランサー】가 배틀로 바니시하는 d에 대해 듣는가. 값이 함수면 「【ランサー（パワー5000以下のシグニ）】」(그 시그니가 맞을 때만, WX24-P1-072)
bool Duel::lancer_hits(CardIdx a, CardIdx d, uint32_t code) {
  if (!has_keyword(a, code)) return false;
  for (Effect* e : affecting(a, code))
    if (!e->value_ref || call_immune(e->value_ref, e->id, d, state.cards.get(a).controller, false)) return true;
  return false;
}

std::vector<Effect*> Duel::player_effects(PlayerId p, uint32_t code) {
  std::vector<Effect*> list, out;
  if (!effects.seen(code)) return out;
  effects.for_each([&](Effect& e) {
    if (e.code == code && (e.type & EFFECT_TYPE_FIELD)) list.push_back(&e);
  });
  for (Effect* e : list) {
    if (!effect_live(*e)) continue;
    PlayerId ctrl = e->owner_player;
    if (e->handler != kNoCard) {
      if (e->is_ability() ? !ability_active(*e) : (e->range && !(location_of(e->handler) & e->range))) continue;
      ctrl = state.cards.get(e->handler).controller;
    }
    if (!(p == ctrl ? e->target_self : e->target_opp)) continue;
    if (effect_suppressed(*e) || (e->condition_ref && !call_condition(e->condition_ref, e->id))) continue;
    out.push_back(e);
  }
  return out;
}

bool Duel::affects(Effect& e, CardIdx c) {
  if (!effect_live(e) || !e.is_continuous()) return false;
  if (e.type & EFFECT_TYPE_SINGLE) {
    if (e.handler != c) return false;
    if (e.is_ability() && !ability_active(e)) return false;
  } else if (e.type & EFFECT_TYPE_FIELD) {
    if (e.handler != kNoCard) {
      if (e.is_ability()) {
        if (!ability_active(e)) return false;
      } else if (e.range && !(location_of(e.handler) & e.range)) {
        return false;
      }
    }
    const Card& card = state.cards.get(c);
    const uint32_t loc = location_of(c);
    if (!loc) return false;
    const PlayerId ctrl = e.handler != kNoCard ? state.cards.get(e.handler).controller : e.owner_player;
    const uint32_t mask = state.zones.get(card.zone).owner == ctrl ? e.target_self : e.target_opp;
    if (!(loc & mask)) return false;
    if (e.target_ref && !call_filter(e.target_ref, e.id, c)) return false;
  } else {
    return false;
  }
  if (e.condition_ref && !call_condition(e.condition_ref, e.id)) return false;
  if (effect_suppressed(e)) return false;
  return !(immune_code(e.code) && !(e.printed && e.handler == c) && immune(c, e));
}

std::vector<Effect*> Duel::affecting(CardIdx c, uint32_t code) {
  std::vector<Effect*> out;
  if (!effects.seen(code)) return out;
  effects.for_each([&](Effect& e) {
    if (e.code == code) out.push_back(&e);
  });
  // for_each 도중 Lua가 효과를 만들 수 있어서 판정은 모은 뒤에 한다
  std::erase_if(out, [&](Effect* e) { return !affects(*e, c); });
  std::stable_sort(out.begin(), out.end(),
                   [&](Effect* a, Effect* b) { return time_of(*a) < time_of(*b); });
  return out;
}

// ── 레이어 1 ──

std::pair<Cid, EffectId> Duel::text_source(CardIdx c) {
  const Cid own = state.cards.get(c).cid;
  Guard g(*this, c, Calc::Text);
  if (!g.active) return {own, kNoEffect};
  auto list = affecting(c, EFFECT_COPY);
  if (list.empty()) return {own, kNoEffect};
  return {static_cast<Cid>(list.back()->value), list.back()->id};
}

Cid Duel::text_of(CardIdx c) { return text_source(c).first; }

// 레조나는 시그니의 한 종류(용어집: レゾナ 1, 설계: 종류). DB에는 レゾナ 비트만 있으므로 여기서 시그니 비트를 붙인다
// 어시스트 루리그 존에 있는 루리그는 어시스트 루리그로 취급(WX26-P1-049 アンリミテッドグロウ！)
uint32_t Duel::type_of(CardIdx c) {
  uint32_t t = data(text_of(c)).type;
  if (t & TYPE_RESONA) t |= TYPE_SIGNI;
  const ZoneId z = state.cards.get(c).zone;
  if (z != kNoZone && state.zones.get(z).kind == ZoneKind::LrigAssist) t |= TYPE_ASSIST_LRIG;
  return t;
}

// ── 레이어 2 ──

uint8_t Duel::color_of(CardIdx c) {
  uint8_t v = data(text_of(c)).color;
  Guard g(*this, c, Calc::Color);
  if (!g.active) return v;
  std::vector<Effect*> list = affecting(c, EFFECT_CHANGE_COLOR);
  auto add = affecting(c, EFFECT_ADD_COLOR);
  list.insert(list.end(), add.begin(), add.end());
  std::stable_sort(list.begin(), list.end(),
                   [&](Effect* a, Effect* b) { return time_of(*a) < time_of(*b); });
  for (Effect* e : list) {
    const uint8_t x = static_cast<uint8_t>(eval_value(*e, c));
    v = e->code == EFFECT_CHANGE_COLOR ? x : static_cast<uint8_t>(v | x);
  }
  return v;
}

std::vector<uint32_t> Duel::classes_of(CardIdx c) {
  std::vector<uint32_t> v = data(text_of(c)).classes;
  Guard g(*this, c, Calc::Classes);
  if (!g.active) return v;
  std::vector<Effect*> list = affecting(c, EFFECT_ADD_CLASS);
  if (effects.seen(EFFECT_SET_CLASS)) {
    auto set = affecting(c, EFFECT_SET_CLASS);
    list.insert(list.end(), set.begin(), set.end());
    std::stable_sort(list.begin(), list.end(), [&](Effect* a, Effect* b) { return time_of(*a) < time_of(*b); });
  }
  for (Effect* e : list) {
    const uint32_t id = static_cast<uint32_t>(eval_value(*e, c));
    if (e->code == EFFECT_SET_CLASS) v.clear();
    if (id && std::find(v.begin(), v.end(), id) == v.end()) v.push_back(id);
  }
  return v;
}

bool Duel::must_target_any(CardIdx c) {
  for (Effect* e : affecting(c, EFFECT_MUST_TARGET))
    if (e->value == 1) return true;
  return false;
}

bool Duel::has_class(CardIdx c, uint32_t sys, uint32_t race) {
  // 「すべてのクラスを持つ」(WX21-021)
  if ((sys || race) && effects.seen(EFFECT_ALL_CLASS) && has_keyword(c, EFFECT_ALL_CLASS)) return true;
  for (uint32_t code : classes_of(c))
    if (class_matches(code, sys, race)) return true;
  return false;
}

// 루리그 타입(용어집: ルリグタイプ). 바꾸는 효과는 아직 없다
std::vector<uint32_t> Duel::lrig_types_of(CardIdx c) {
  const auto& chosen = state.cards.get(c).chosen_lrig_types;
  std::vector<uint32_t> v = chosen.empty() ? data(text_of(c)).lrig_types : chosen;
  // 계산 중인 카드를 다시 물으면 추가 타입 없이(서로 상대 타입을 얻는 WXEX2-23 미러). 이미 가진 타입은 또 얻어도 그대로라 결과는 같다
  if (std::find(lrig_types_busy_.begin(), lrig_types_busy_.end(), c) != lrig_types_busy_.end()) return v;
  lrig_types_busy_.push_back(c);
  struct Pop {
    std::vector<CardIdx>& busy;
    ~Pop() { busy.pop_back(); }
  } pop{lrig_types_busy_};
  // 「ルリグタイプを追加で得る」(WDK17-001)
  for (Effect* e : affecting(c, EFFECT_ADD_LRIG_TYPE)) {
    const uint32_t t = static_cast<uint32_t>(eval_value(*e, c));
    if (t && std::find(v.begin(), v.end(), t) == v.end()) v.push_back(t);
  }
  return v;
}

// 기본 값을 바꾸는 효과(가장 나중 것). 없으면 printed
int32_t Duel::base_value(CardIdx c, uint32_t code, int32_t printed) {
  Effect* last = nullptr;
  for (Effect* e : affecting(c, code))
    if (!last || time_of(*e) >= time_of(*last)) last = e;
  return last ? eval_value(*last, c) : printed;
}

int32_t Duel::level_of(CardIdx c) {
  int32_t v = data(text_of(c)).level;
  Guard g(*this, c, Calc::Level);
  if (!g.active) return v;
  v = base_value(c, EFFECT_SET_BASE_LEVEL, v);
  std::vector<Effect*> list = affecting(c, EFFECT_CHANGE_LEVEL);
  auto upd = affecting(c, EFFECT_UPDATE_LEVEL);
  list.insert(list.end(), upd.begin(), upd.end());
  std::stable_sort(list.begin(), list.end(),
                   [&](Effect* a, Effect* b) { return time_of(*a) < time_of(*b); });
  for (Effect* e : list) {
    const int32_t x = eval_value(*e, c);
    v = e->code == EFFECT_CHANGE_LEVEL ? x : v + x;
  }
  return std::max(0, v);  // 레벨은 0 미만이 되지 않는다(WD22-018)
}

int32_t Duel::limit_of(CardIdx c) {
  int32_t v = data(text_of(c)).limit;
  Guard g(*this, c, Calc::Limit);
  if (!g.active) return v;
  v = base_value(c, EFFECT_SET_BASE_LIMIT, v);
  for (Effect* e : affecting(c, EFFECT_UPDATE_LIMIT)) v += eval_value(*e, c);
  // 【リミットアッパー】: 장의 루리그가 1체이고 그 루리그가 레벨 3 이상이면 リミット +2(WX24-P1-031 FAQ 1)
  const Card& card = state.cards.get(c);
  if (players[card.controller].limit_upper && card.zone != kNoZone && state.zones.get(card.zone).kind == ZoneKind::LrigCenter &&
      occupant(card.zone) == c && lrig_count(card.controller) == 1 && level_of(c) >= 3)
    v += 2;
  return v;
}

// ── 레이어 3 ──
// 인쇄 능력이 바탕이고, 획득·상실을 타임스탬프 순서로 적용한다.
// 상실은 그 시점에 가진 능력만 지우고 나중에 얻은 능력은 남는다(SPK01-13 FAQ 5, SP23-009 FAQ 3).

bool Duel::gain_blocked(CardIdx c, const Effect& e) {
  if (!effects.seen(EFFECT_NO_GAIN_ABILITY)) return false;
  const PlayerId ctrl = state.cards.get(c).controller;
  for (Effect* ng : affecting(c, EFFECT_NO_GAIN_ABILITY)) {
    if (ng->value == 1 && e.owner_player == ctrl) continue;  // 「対戦相手の効果によって」
    // 계속 주어지는 부여(EFFECT_GRANT 복제·다른 카드의 FIELD 키워드)는 언제든 막는다. 한 번 준 것은 이 효과보다 나중 것만
    const bool continuous = e.grant_parent != kNoEffect || (e.type & EFFECT_TYPE_FIELD);
    if (continuous || time_of(e) > time_of(*ng)) return true;
  }
  return false;
}

std::pair<size_t, size_t> Duel::printed_abilities(CardIdx c) {
  auto [text, copy] = text_source(c);
  size_t total = 0, now = 0;
  effects.for_each([&](Effect& e) {
    if (e.handler == c && e.printed && e.text_cid == text && e.copy_of == copy && effect_live(e)) ++total;
  });
  for (EffectId id : abilities_of(c))
    if (const Effect* e = effects.get(id); e && e->printed) ++now;
  return {total, now};
}

Duel::CardStateView Duel::card_state(CardIdx c) {
  CardStateView v;
  const auto [total, now] = printed_abilities(c);
  if (now < total) v.flags |= now == 0 ? 3u : 1u;
  if (effects.seen(EFFECT_ALL_CLASS) && has_keyword(c, EFFECT_ALL_CLASS)) v.flags |= 4;
  v.classes = classes_of(c);
  v.lrig_types = lrig_types_of(c);
  return v;
}

std::vector<EffectId> Duel::abilities_of(CardIdx c) {
  auto [text, copy] = text_source(c);
  std::vector<EffectId> set;
  effects.for_each([&](Effect& e) {
    if (e.handler == c && e.printed && e.text_cid == text && e.copy_of == copy && effect_live(e))
      set.push_back(e.id);
  });
  Guard g(*this, c, Calc::Abilities);
  if (!g.active) return set;

  struct Op {
    uint64_t t;
    EffectId add;  // kNoEffect = 전부 상실 (keep != kNoEffect면 keep만 남기고 상실)
    EffectId keep = kNoEffect;
  };
  std::vector<Op> ops;
  std::vector<Effect*> granted;
  effects.for_each([&](Effect& e) {
    if (e.handler == c && e.granted) granted.push_back(&e);
  });
  for (Effect* e : granted)
    if (grant_holds(c, *e)) ops.push_back({time_of(*e), e->id, kNoEffect});
  for (const auto& [t, keep] : ability_losses(c)) ops.push_back({t, kNoEffect, keep});
  std::stable_sort(ops.begin(), ops.end(), [](const Op& a, const Op& b) { return a.t < b.t; });
  for (const Op& op : ops) {
    if (op.add == kNoEffect) {
      if (op.keep == kNoEffect)
        set.clear();
      else
        std::erase_if(set, [&](EffectId id) { return id != op.keep; });
    } else {
      set.push_back(op.add);
    }
  }
  return set;
}

// ── 레이어 4·5 ──
// 설정을 먼저, 증감을 나중에 적용한다(WXK10-054 FAQ 2).

// 사용 리미트(WX22-025 FAQ: 「レベルは５ですが、…リミットは１０として扱われます」). 없으면 레벨
int32_t Duel::limit_cost_of(CardIdx c) {
  const int32_t v = data(text_of(c)).limit_cost;
  return v > 0 ? v : level_of(c);
}

int32_t Duel::power_raw(CardIdx c) {
  int32_t base = data(text_of(c)).power;
  if (base < 0) base = kPowerInfinity;
  Guard g(*this, c, Calc::Power);
  if (!g.active) return base;
  int32_t v = base;
  // 「対戦相手の効果によって、シグニのパワーは増減しない」(WX05-024): 그 능력을 가진 플레이어의 상대가 만든 변경은 무시
  // value 0 = 증감 모두, 1 = 감소만(「減少しない」 WX22-Re04), 2 = 증가만(「＋されない」 WX22-013),
  // 3 = 【常】 능력(얻은 것·チーム常 포함)의 증가만(「対戦相手の【常】能力の効果によって…＋されない」 WXDi-P14-048. 효과가 만든 수정은 그대로, FAQ 1)
  uint8_t blocked = 0, block_dec = 0, block_inc = 0, block_inc_cont = 0;  // 비트 p: p가 만든 변경은 무시
  auto add_block = [&](int32_t mode, PlayerId by) {
    const uint8_t bit = static_cast<uint8_t>(1u << by);
    (mode == 1 ? block_dec : mode == 2 ? block_inc : mode == 3 ? block_inc_cont : blocked) |= bit;
  };
  // 플레이어에 걸면 모든 시그니, 카드에 걸면(「対戦相手の効果によって、あなたの＜空獣＞…のパワーは増減しない」 WX12-033) 그 카드의 컨트롤러의 상대가 만든 것을 무시.
  // 카드에 건 것은 value에 4를 더하면 컨트롤러 자신이 만든 변경을 막는다(「対戦相手の効果によって、対戦相手のシグニのパワーは＋されない」 WXK03-018: 6)
  if (effects.seen(EFFECT_NO_OPP_POWER)) {
    for (PlayerId p = 0; p < 2; ++p)
      for (Effect* e : player_effects(p, EFFECT_NO_OPP_POWER))
        if (player_form(*e)) add_block(e->value, opponent(p));
    for (Effect* e : affecting(c, EFFECT_NO_OPP_POWER)) {
      if (player_form(*e)) continue;
      const PlayerId ctrl = state.cards.get(c).controller;
      add_block(e->value & 3, (e->value & 4) ? ctrl : opponent(ctrl));
    }
  }
  // 시그니에 인쇄된 수정(「このシグニのパワーは＋…」)도 그 시그니 컨트롤러의 효과라 막는다(사용자 결정 2026-12-14)
  auto ok = [&](const Effect* e) {
    if (!blocked) return true;
    const PlayerId by = e->handler != kNoCard && (e->type & EFFECT_TYPE_FIELD) ? state.cards.get(e->handler).controller : e->owner_player;
    return by >= 2 || !(blocked & (1u << by));
  };
  for (Effect* e : affecting(c, EFFECT_SET_BASE_POWER)) v = eval_value(*e, c);
  for (Effect* e : affecting(c, EFFECT_SET_POWER))
    if (ok(e)) v = eval_value(*e, c);
  // 「…のパワーが対戦相手の効果によって＋(－)される場合、代わりに－(＋)される」(EFFECT_INVERT_POWER, value = POWER_INVERT_*):
  // 효과를 가진 쪽의 상대가 만든 증감을 뒤집는다. 플레이어에 걸면 상대 시그니(WX09-021), 카드에 걸면 그 카드(WXDi-P00-039)
  const PlayerId owner_c = state.cards.get(c).controller;
  uint8_t inv_plus = 0, inv_minus = 0;  // 비트 by: by가 만든 ＋/－를 뒤집는다
  if (effects.seen(EFFECT_INVERT_POWER) && owner_c < 2) {
    auto add_inv = [&](int32_t v, PlayerId by) {
      if (v & POWER_INVERT_PLUS) inv_plus |= static_cast<uint8_t>(1u << by);
      if (v & POWER_INVERT_MINUS) inv_minus |= static_cast<uint8_t>(1u << by);
    };
    for (Effect* e : player_effects(opponent(owner_c), EFFECT_INVERT_POWER))
      if (player_form(*e)) add_inv(e->value, owner_c);
    for (Effect* e : affecting(c, EFFECT_INVERT_POWER))
      if (!player_form(*e)) add_inv(e->value, opponent(owner_c));
  }
  for (Effect* e : affecting(c, EFFECT_UPDATE_POWER)) {
    if (!ok(e)) continue;
    int32_t x = eval_value(*e, c);
    if (block_dec | block_inc | block_inc_cont) {
      const PlayerId by = e->handler != kNoCard && (e->type & EFFECT_TYPE_FIELD) ? state.cards.get(e->handler).controller : e->owner_player;
      const bool cont = e->is_ability() && ability_type_of(*e) == ABILITY_CONTINUOUS;
      if (by < 2 && (((x < 0) && (block_dec & (1u << by))) || ((x > 0) && (block_inc & (1u << by))) ||
                             ((x > 0) && cont && (block_inc_cont & (1u << by)))))
        continue;
    }
    if (inv_plus | inv_minus) {
      const PlayerId by = e->handler != kNoCard && (e->type & EFFECT_TYPE_FIELD) ? state.cards.get(e->handler).controller : e->owner_player;
      if (by < 2 && (((x > 0) && (inv_plus & (1u << by))) || ((x < 0) && (inv_minus & (1u << by))))) x = -x;
    }
    v += x;
  }
  // 「パワーはＮより大きくならない」: 더하고 뺀 뒤 마지막에 자른다(WX22-022 FAQ 3)
  if (effects.seen(EFFECT_POWER_CAP))
    for (Effect* e : affecting(c, EFFECT_POWER_CAP)) v = std::min(v, eval_value(*e, c));
  return v;
}

int32_t Duel::power_of(CardIdx c) { return std::max(0, power_raw(c)); }

uint32_t Duel::any_levels(CardIdx c) {
  const int32_t lv = level_of(c);
  uint32_t mask = lv >= 0 && lv < 32 ? 1u << lv : 0;
  const PlayerId owner = state.cards.get(c).owner;
  if (!chain.empty() && chain.back().player != owner) return mask;
  for (Effect* e : affecting(c, EFFECT_ANY_LEVEL)) mask |= e->value ? static_cast<uint32_t>(e->value) : 0b11110u;
  return mask;
}

void Duel::lose_gained(CardIdx c) {
  EffectId id = effects.create();
  Effect& l = *effects.get(id);
  l.type = EFFECT_TYPE_SINGLE;
  l.code = EFFECT_LOSE_GAINED;
  l.reset = RESET_PHASE | PHASE_END;
  for (uint32_t code : {EFFECT_LANCER, EFFECT_S_LANCER, EFFECT_DOUBLE_CRUSH, EFFECT_TRIPLE_CRUSH, EFFECT_ASSASSIN, EFFECT_SHADOW, EFFECT_SHOOT})
    for (Effect* e : affecting(c, code))
      if (!(e->printed && e->handler == c && !e->condition_ref)) effects.get(id)->snapshot.push_back({e->id, kNoObj});
  register_effect(id, c);
  effects.get(id)->bind_oid = state.cards.get(c).oid;
}

bool Duel::has_keyword(CardIdx c, uint32_t code) {
  auto list = affecting(c, code);
  if (list.empty()) return false;
  // 키워드 능력(【ランサー】 등)을 다른 카드의 【常】(FIELD)으로 얻는 것도 「新たに得られない」로 막는다.
  // 이 카드에 준 것(aux.GrantKeyword)은 abilities_of에서 걸러진다
  static constexpr uint32_t kKeywordAbilities[] = {EFFECT_LANCER, EFFECT_S_LANCER, EFFECT_DOUBLE_CRUSH, EFFECT_TRIPLE_CRUSH,
                                                  EFFECT_ASSASSIN, EFFECT_SHADOW, EFFECT_SHOOT};
  const bool keyword = std::find(std::begin(kKeywordAbilities), std::end(kKeywordAbilities), code) != std::end(kKeywordAbilities);
  // 「効果によって得ている能力を失う」: 그때 주던 효과는 이 카드에 대해 없는 것으로
  if (keyword && effects.seen(EFFECT_LOSE_GAINED))
    for (Effect* l : affecting(c, EFFECT_LOSE_GAINED)) {
      std::erase_if(list, [&](Effect* e) {
        return std::any_of(l->snapshot.begin(), l->snapshot.end(), [&](const auto& s) { return s.first == e->id; });
      });
      if (list.empty()) return false;
    }
  if (effects.seen(EFFECT_NO_GAIN_ABILITY) && keyword) {
    std::erase_if(list, [&](Effect* e) { return e->handler != c && gain_blocked(c, *e); });
    if (list.empty()) return false;
  }
  if (effects.seen(EFFECT_LOSE_KEYWORD))
    for (Effect* e : affecting(c, EFFECT_LOSE_KEYWORD)) {
      if (static_cast<uint32_t>(eval_value(*e, c)) != code) continue;
      if (!(e->property & EFFECT_FLAG_LOSE_TIMED)) return false;
      const uint64_t t = time_of(*e);
      // 「新たに得られない」(EFFECT_FLAG_NO_NEW): 뒤에 나온 것도 「得る」면 잃는다. 「持つ」(EFFECT_FLAG_HAS)는 나온 순서대로(WX19-002 FAQ 13)
      const bool no_new = e->property & EFFECT_FLAG_NO_NEW;
      std::erase_if(list, [&](Effect* g) {
        return (g->handler == c && g->printed) || time_of(*g) < t || (no_new && !(g->property & EFFECT_FLAG_HAS));
      });
      if (list.empty()) return false;
    }
  return true;
}

// ── 크로스(용어집: クロスシグニ, クロス条件) ──

bool Duel::cross_to(CardIdx c, CardIdx partner, int64_t side) {
  auto is = [&](const Effect* e, CardIdx o) {
    const Cid t = text_of(o), alias = data(t).alias;
    const Cid want = static_cast<Cid>(e->value);
    return want == t || (alias && want == alias);
  };
  const auto list = affecting(c, EFFECT_CROSS);
  // 「かつ」: 표시된 조건을 모두 채우지 않으면 한쪽만으로는 크로스하지 않는다(WX13-031 FAQ 1)
  const ZoneId z = state.cards.get(c).zone;
  for (Effect* e : list) {
    if (!(e->property & EFFECT_FLAG_CROSS_ALL)) continue;
    const ZoneId pz = e->label == CROSS_LEFT ? state.zones.right(z) : state.zones.left(z);
    const CardIdx o = pz == kNoZone ? kNoCard : occupant(pz);
    if (o == kNoCard || !is(e, o)) return false;
  }
  const Cid t = text_of(partner);
  const Cid alias = data(t).alias;
  for (Effect* e : list) {
    const Cid want = static_cast<Cid>(e->value);
    if (e->label == side && (want == t || (alias && want == alias))) return true;
  }
  return false;
}

std::vector<CardIdx> Duel::cross_group(CardIdx c) {
  std::vector<CardIdx> group{c};
  for (size_t i = 0; i < group.size(); ++i) {
    const CardIdx x = group[i];
    const Card& card = state.cards.get(x);
    if (card.zone == kNoZone || card.host != kNoCard || state.zones.get(card.zone).kind != ZoneKind::Signi) continue;
    auto link = [&](ZoneId z, int64_t mine, int64_t theirs) {
      const CardIdx o = z == kNoZone ? kNoCard : occupant(z);
      if (o == kNoCard || std::find(group.begin(), group.end(), o) != group.end()) return;
      if (cross_to(x, o, mine) || cross_to(o, x, theirs)) group.push_back(o);
    };
    link(state.zones.left(card.zone), CROSS_RIGHT, CROSS_LEFT);
    link(state.zones.right(card.zone), CROSS_LEFT, CROSS_RIGHT);
  }
  if (group.size() == 1) group.clear();
  return group;
}

uint8_t Duel::pay_color(CardIdx c) {
  if (has_keyword(c, EFFECT_MULTI_ENA)) return COLOR_WHITE | COLOR_RED | COLOR_BLUE | COLOR_GREEN | COLOR_BLACK;
  uint8_t col = color_of(c);
  if (effects.seen(EFFECT_ADD_PAY_COLOR))
    for (Effect* e : affecting(c, EFFECT_ADD_PAY_COLOR)) col |= static_cast<uint8_t>(eval_value(*e, c));
  return col;
}

}  // namespace wx
