// Lua 바인딩. 유프로 스크립트 구조(GetID, initial_effect, Effect.CreateEffect…)를 따른다.
// Lua는 C++로 빌드한 것을 쓰므로 lua.hpp(extern "C")가 아니라 lua.h를 직접 포함한다.
#include <lauxlib.h>
#include <lua.h>
#include <lualib.h>

#include <algorithm>
#include <memory>

#include "cost.h"
#include "duel.h"
#include "lua_sandbox.h"
#include "wx_api.h"

namespace wx {

struct CardUD {
  CardIdx idx;
};
struct EffectUD {
  EffectId id;
};

struct ScriptAccess {
  static Duel& duel(lua_State* L) { return **static_cast<Duel**>(lua_getextraspace(L)); }
};

namespace {

constexpr const char* kCardMeta = "Card";
constexpr const char* kEffectMeta = "Effect";

// UTF-8 BOM을 뗀다. Windows 메모장 등으로 저장한 스크립트(오리카)도 읽히게
void strip_bom(std::string& code) {
  if (code.size() >= 3 && code.compare(0, 3, "\xEF\xBB\xBF") == 0) code.erase(0, 3);
}

Duel& D(lua_State* L) { return ScriptAccess::duel(L); }

// 같은 카드·효과는 항상 같은 userdata로 넘겨서 Lua의 == 비교가 되게 한다
void push_cached(lua_State* L, const char* cache, const char* meta, lua_Integer key, uint32_t value) {
  lua_getfield(L, LUA_REGISTRYINDEX, cache);
  if (lua_rawgeti(L, -1, key) == LUA_TNIL) {
    lua_pop(L, 1);
    auto* ud = static_cast<uint32_t*>(lua_newuserdatauv(L, sizeof(uint32_t), 0));
    *ud = value;
    luaL_setmetatable(L, meta);
    lua_pushvalue(L, -1);
    lua_rawseti(L, -3, key);
  }
  lua_remove(L, -2);
}

void push_card(lua_State* L, CardIdx c) {
  if (c == kNoCard) {
    lua_pushnil(L);
    return;
  }
  push_cached(L, "wx_cards", kCardMeta, static_cast<lua_Integer>(c) + 1, c);
}

void push_effect(lua_State* L, EffectId e) {
  if (e == kNoEffect) {
    lua_pushnil(L);
    return;
  }
  push_cached(L, "wx_effects", kEffectMeta, e, e);
}

CardIdx check_card(lua_State* L, int i) { return static_cast<CardUD*>(luaL_checkudata(L, i, kCardMeta))->idx; }

Effect& check_effect(lua_State* L, int i) {
  EffectId id = static_cast<EffectUD*>(luaL_checkudata(L, i, kEffectMeta))->id;
  return *D(L).effects.get(id);
}

PlayerId check_player(lua_State* L, int i) {
  const lua_Integer p = luaL_checkinteger(L, i);
  luaL_argcheck(L, p == 0 || p == 1, i, "플레이어는 0 또는 1");
  return static_cast<PlayerId>(p);
}
ZoneId check_zone(lua_State* L, int i) {
  const lua_Integer z = luaL_checkinteger(L, i);
  luaL_argcheck(L, z >= 0 && z < static_cast<lua_Integer>(D(L).state.zones.size()), i, "없는 존 번호");
  return static_cast<ZoneId>(z);
}
size_t check_count(lua_State* L, int i) { return static_cast<size_t>(std::max<lua_Integer>(0, luaL_checkinteger(L, i))); }
uint32_t check_u32(lua_State* L, int i) { return static_cast<uint32_t>(luaL_checkinteger(L, i)); }

int ref_function(lua_State* L, int i, int old) {
  luaL_checktype(L, i, LUA_TFUNCTION);
  if (old) luaL_unref(L, LUA_REGISTRYINDEX, old);
  lua_pushvalue(L, i);
  return luaL_ref(L, LUA_REGISTRYINDEX);
}

// ── 전역 ──

int l_GetID(lua_State* L) {
  lua_getfield(L, LUA_REGISTRYINDEX, "wx_cur_table");
  lua_getfield(L, LUA_REGISTRYINDEX, "wx_cur_id");
  return 2;
}

// math.random은 코어 PRNG로 바꾼다(결정론)
int l_random(lua_State* L) {
  Rng& r = D(L).state.rng;
  lua_Integer lo = 1, hi;
  switch (lua_gettop(L)) {
    case 0:
      lua_pushnumber(L, static_cast<lua_Number>(r.next_u64() >> 11) * (1.0 / 9007199254740992.0));
      return 1;
    case 1: hi = luaL_checkinteger(L, 1); break;
    default:
      lo = luaL_checkinteger(L, 1);
      hi = luaL_checkinteger(L, 2);
  }
  luaL_argcheck(L, lo <= hi, 1, "interval is empty");
  lua_pushinteger(L, lo + r.below(static_cast<uint32_t>(hi - lo + 1)));
  return 1;
}

int l_randomseed(lua_State*) { return 0; }

// ── Effect ──

int e_CreateEffect(lua_State* L) {
  Duel& d = D(L);
  CardIdx c = check_card(L, 1);
  EffectId id = d.effects.create();
  Effect& e = *d.effects.get(id);
  e.owner_card = c;
  e.owner_player = d.state.cards.get(c).controller;
  push_effect(L, id);
  return 1;
}

int e_SetType(lua_State* L) { check_effect(L, 1).type = check_u32(L, 2); return 0; }
// e:SetOwnerPlayer(p) — 효과를 가진 플레이어를 바꾼다(「対戦相手は以下の能力を得る」 WXDi-P11-002: 그 능력의 플레이어는 상대)
int e_SetOwnerPlayer(lua_State* L) { check_effect(L, 1).owner_player = check_player(L, 2); return 0; }
int e_SetCode(lua_State* L) {
  check_effect(L, 1).code = check_u32(L, 2);
  D(L).effects.mark(check_u32(L, 2));
  return 0;
}
int e_SetProperty(lua_State* L) { check_effect(L, 1).property = check_u32(L, 2); return 0; }
int e_GetProperty(lua_State* L) { lua_pushinteger(L, check_effect(L, 1).property); return 1; }
int e_IsHasProperty(lua_State* L) { lua_pushboolean(L, (check_effect(L, 1).property & check_u32(L, 2)) != 0); return 1; }
// c:GetLayerIndices() — 이 카드에 인쇄된 《レイヤーアイコン》 능력(EFFECT_FLAG_LAYER)의 번호들(번호가 없으면 0 하나)
int c_GetLayerIndices(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  std::vector<uint32_t> out;
  d.effects.for_each([&](Effect& e) {
    const uint32_t i = layer_index(e.property);
    if (e.handler == c && e.printed && (e.property & EFFECT_FLAG_LAYER) && std::find(out.begin(), out.end(), i) == out.end())
      out.push_back(i);
  });
  std::sort(out.begin(), out.end());
  lua_newtable(L);
  for (size_t i = 0; i < out.size(); ++i) {
    lua_pushinteger(L, out[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  return 1;
}
// 능력의 분류(ABILITY_*)
int e_SetAbilityType(lua_State* L) { check_effect(L, 1).ability_type = check_u32(L, 2); return 0; }
int e_GetAbilityType(lua_State* L) { lua_pushinteger(L, ability_type_of(check_effect(L, 1))); return 1; }
int e_IsAbilityType(lua_State* L) { lua_pushboolean(L, (ability_type_of(check_effect(L, 1)) & check_u32(L, 2)) != 0); return 1; }
int e_SetRange(lua_State* L) { check_effect(L, 1).range = check_u32(L, 2); return 0; }

int e_SetTargetRange(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.target_self = check_u32(L, 2);
  e.target_opp = check_u32(L, 3);
  return 0;
}

// 정수, 함수(e,c), 문자열(클래스 등은 intern id로 저장)
int e_SetValue(lua_State* L) {
  Effect& e = check_effect(L, 1);
  if (!lua_isfunction(L, 2) && e.value_ref) {  // 함수였던 값을 정수로 바꾼다
    luaL_unref(L, LUA_REGISTRYINDEX, e.value_ref);
    e.value_ref = 0;
  }
  if (lua_isfunction(L, 2)) {
    e.value_ref = ref_function(L, 2, e.value_ref);
  } else if (lua_type(L, 2) == LUA_TSTRING) {
    e.value = static_cast<int32_t>(D(L).intern(lua_tostring(L, 2)));
  } else {
    e.value = static_cast<int32_t>(luaL_checkinteger(L, 2));
  }
  return 0;
}

int e_SetTarget(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.target_ref = ref_function(L, 2, e.target_ref);
  return 0;
}

int e_SetDeclare(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.declare_ref = ref_function(L, 2, e.declare_ref);
  return 0;
}

// e:SetCheck(f) — EFFECT_RESONA: 고른 출현 조건 조합을 검증한다. f(g) → bool
// e:SetFlipTo(cid) — EFFECT_RESONA: 이 출현 조건으로 내면 다른 면 cid로 낸다(양면 레조나)
int e_SetFlipTo(lua_State* L) {
  check_effect(L, 1).flip_to = static_cast<Cid>(luaL_checkinteger(L, 2));
  return 0;
}

int e_SetCheck(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.check_ref = ref_function(L, 2, e.check_ref);
  return 0;
}

// e:SetMinCost(f) — 「使用コストは…減る」 아츠·스펠: f(e,tp) → 가장 많이 줄였을 때의 에나 코스트. 실제 코스트는 SetDeclare에서 Duel.SetUseCost로
// e:SetPayLimit(f) — 「使用コストに含まれる《無》コストは…でしか支払えない」: f(e, c) → 《無》를 낼 수 있는 색 비트
int e_SetPayLimit(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.pay_limit_ref = ref_function(L, 2, e.pay_limit_ref);
  return 0;
}
int e_SetMinCost(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.min_cost_ref = ref_function(L, 2, e.min_cost_ref);
  return 0;
}

int e_SetOperation(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.operation_ref = ref_function(L, 2, e.operation_ref);
  return 0;
}

int e_SetCondition(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.condition_ref = ref_function(L, 2, e.condition_ref);
  return 0;
}

int e_SetReset(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.reset = check_u32(L, 2);
  e.reset_count = static_cast<uint32_t>(luaL_optinteger(L, 3, 1));
  return 0;
}

int e_SetLabel(lua_State* L) { check_effect(L, 1).label = luaL_checkinteger(L, 2); return 0; }
int e_SetDescription(lua_State* L) { check_effect(L, 1).desc = static_cast<uint32_t>(luaL_checkinteger(L, 2)); return 0; }
int e_GetValue(lua_State* L) { lua_pushinteger(L, check_effect(L, 1).value); return 1; }
int e_GetDescription(lua_State* L) { lua_pushinteger(L, check_effect(L, 1).desc); return 1; }
int e_GetLabel(lua_State* L) { lua_pushinteger(L, check_effect(L, 1).label); return 1; }
int e_GetHandler(lua_State* L) { push_card(L, check_effect(L, 1).handler); return 1; }
int e_GetOwner(lua_State* L) { push_card(L, check_effect(L, 1).owner_card); return 1; }
int e_GetOwnerPlayer(lua_State* L) { lua_pushinteger(L, check_effect(L, 1).owner_player); return 1; }

int e_GetHandlerPlayer(lua_State* L) {
  Effect& e = check_effect(L, 1);
  PlayerId p = e.handler != kNoCard ? D(L).state.cards.get(e.handler).controller : e.owner_player;
  lua_pushinteger(L, p);
  return 1;
}

// ── Card ──

// 카드에 건 효과의 처리 기록(wx_set_trace): 파워 증감은 값과 같이
void trace_grant(Duel& d, CardIdx c, const Effect& e) {
  if (!d.trace) return;
  const char* f = e.code == EFFECT_UPDATE_POWER ? "UpdatePower" : e.code == EFFECT_SET_POWER ? "SetPower" : "RegisterEffect";
  d.trace_card(f, c, e.code, e.value_ref ? 0 : e.value);
}

int c_RegisterEffect(lua_State* L) {
  CardIdx c = check_card(L, 1);
  Effect& e = check_effect(L, 2);
  Duel& d = D(L);
  trace_grant(d, c, e);
  d.register_effect(e.id, c);
  if (e.owner_card != c && !d.chain.empty()) d.note_arts_hit(c, d.chain.back().effect);
  return 0;
}

int c_GrantEffect(lua_State* L) {
  CardIdx c = check_card(L, 1);
  Effect& e = check_effect(L, 2);
  trace_grant(D(L), c, e);
  D(L).grant_effect(e.id, c);
  return 0;
}

int c_GetCode(lua_State* L) { lua_pushinteger(L, D(L).text_of(check_card(L, 1))); return 1; }
int c_GetOriginalCode(lua_State* L) { lua_pushinteger(L, D(L).state.cards.get(check_card(L, 1)).cid); return 1; }
// c:GetOriginalLevel() — 카드에 표기된 레벨(「基本レベル」를 바꾸는 효과의 대상 판정, WXDi-P01-039)
// c:GetOriginalPower() — 카드에 표기된 파워(「表記されているパワーと異なるパワー」, WXDi-P06-042)
int c_GetOriginalPower(lua_State* L) {
  Duel& d = D(L);
  lua_pushinteger(L, d.data(d.text_of(check_card(L, 1))).power);
  return 1;
}
int c_GetOriginalLevel(lua_State* L) {
  Duel& d = D(L);
  lua_pushinteger(L, d.data(d.text_of(check_card(L, 1))).level);
  return 1;
}
int c_GetPower(lua_State* L) { lua_pushinteger(L, D(L).power_of(check_card(L, 1))); return 1; }
// c:GetBasePower() — 카드에 표기된 파워(「表記されているパワー」, WX22-047)
int c_GetBasePower(lua_State* L) {
  Duel& d = D(L);
  lua_pushinteger(L, d.data(d.text_of(check_card(L, 1))).power);
  return 1;
}
int c_GetLevel(lua_State* L) { lua_pushinteger(L, D(L).level_of(check_card(L, 1))); return 1; }
int c_GetColor(lua_State* L) { lua_pushinteger(L, D(L).color_of(check_card(L, 1))); return 1; }
int c_IsColor(lua_State* L) { lua_pushboolean(L, (D(L).color_of(check_card(L, 1)) & check_u32(L, 2)) != 0); return 1; }
int c_IsType(lua_State* L) { lua_pushboolean(L, (D(L).type_of(check_card(L, 1)) & check_u32(L, 2)) != 0); return 1; }
int c_IsSigni(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  bool ok = (d.type_of(c) & TYPE_SIGNI) != 0;
  if (!ok && d.effects.seen(EFFECT_TREAT_SIGNI) && !d.chain.empty() &&
      d.chain.back().player == d.state.cards.get(c).controller && d.has_keyword(c, EFFECT_TREAT_SIGNI))
    ok = true;
  lua_pushboolean(L, ok);
  return 1;
}
// c:IsClass(sys, race): 0은 「아무거나」. 예: c:IsClass(0, RACE_YUGU), c:IsClass(SYS_SEIZOU, 0)
int c_IsClass(lua_State* L) {
  const uint32_t sys = check_u32(L, 2), race = check_u32(L, 3);
  if (!sys && !race) return luaL_error(L, "IsClass: 系統과 種族이 둘 다 0");
  lua_pushboolean(L, D(L).has_class(check_card(L, 1), sys, race));
  return 1;
}
int c_IsInfected(lua_State* L) { lua_pushboolean(L, D(L).infected(check_card(L, 1))); return 1; }
int c_IsBloodArmed(lua_State* L) { lua_pushboolean(L, (D(L).state.cards.get(check_card(L, 1)).flags & CF_BLOOD) != 0); return 1; }
int c_IsCross(lua_State* L) { lua_pushboolean(L, D(L).is_cross(check_card(L, 1))); return 1; }
// 《クロスアイコン》を持つ: 크로스 조건을 가진 카드(어느 위치든)
int c_HasCrossIcon(lua_State* L) { lua_pushboolean(L, D(L).has_keyword(check_card(L, 1), EFFECT_CROSS)); return 1; }
// c:HasGuardIcon() — 인쇄된 《ガードアイコン》(카드 데이터)
int c_HasGuardIcon(lua_State* L) {
  Duel& d = D(L);
  lua_pushboolean(L, d.data(d.text_of(check_card(L, 1))).guard);
  return 1;
}
// c:IsTeam(name) — 「＜X＞のルリグ」: 그 팀 표기를 가졌는가. 이름이 없으면 팀 표기가 있는가(「【チーム】を持つシグニ」, WXDi-P16-094)
int c_IsTeam(lua_State* L) {
  Duel& d = D(L);
  const auto& teams = d.data(d.text_of(check_card(L, 1))).teams;
  if (lua_isnoneornil(L, 2)) {
    lua_pushboolean(L, !teams.empty());
    return 1;
  }
  lua_pushboolean(L, std::find(teams.begin(), teams.end(), std::string(luaL_checkstring(L, 2))) != teams.end());
  return 1;
}
int c_IsSameName(lua_State* L) { lua_pushboolean(L, D(L).same_name(check_card(L, 1), check_card(L, 2))); return 1; }
int c_IsLrigType(lua_State* L) {
  const auto t = D(L).lrig_types_of(check_card(L, 1));
  lua_pushboolean(L, std::find(t.begin(), t.end(), check_u32(L, 2)) != t.end());
  return 1;
}
int c_GetLocation(lua_State* L) { lua_pushinteger(L, D(L).location_of(check_card(L, 1))); return 1; }
int c_IsLocation(lua_State* L) { lua_pushboolean(L, (D(L).location_of(check_card(L, 1)) & check_u32(L, 2)) != 0); return 1; }
// 직전에 있던 곳(「デッキから場に出た場合」「場から手札に戻ったとき」)
int c_GetPreviousLocation(lua_State* L) { lua_pushinteger(L, D(L).state.cards.get(check_card(L, 1)).prev_loc); return 1; }
int c_IsPreviousLocation(lua_State* L) {
  lua_pushboolean(L, (D(L).state.cards.get(check_card(L, 1)).prev_loc & check_u32(L, 2)) != 0);
  return 1;
}
int c_GetControler(lua_State* L) { lua_pushinteger(L, D(L).state.cards.get(check_card(L, 1)).controller); return 1; }
int c_GetOwner(lua_State* L) { lua_pushinteger(L, D(L).state.cards.get(check_card(L, 1)).owner); return 1; }
int c_IsFaceup(lua_State* L) { lua_pushboolean(L, D(L).state.cards.get(check_card(L, 1)).face_up); return 1; }
int c_IsDown(lua_State* L) { lua_pushboolean(L, (D(L).state.cards.get(check_card(L, 1)).flags & CF_DOWN) != 0); return 1; }
// c:IsUpByEffectThisTurn() — 이 턴에 효과로 다운 상태에서 업했는가(WX14-070)
int c_IsUpByEffectThisTurn(lua_State* L) {
  Duel& d = D(L);
  lua_pushboolean(L, d.state.cards.get(check_card(L, 1)).effect_up_turn == d.turn_count + 1);
  return 1;
}
int c_IsUp(lua_State* L) { lua_pushboolean(L, (D(L).state.cards.get(check_card(L, 1)).flags & CF_DOWN) == 0); return 1; }
// c:IsPreviousUp() / c:IsPreviousFrozen() — 직전 존(장)에서 업·동결 상태였는가
int c_IsPreviousUp(lua_State* L) { lua_pushboolean(L, !(D(L).state.cards.get(check_card(L, 1)).prev_flags & CF_DOWN)); return 1; }
int c_IsPreviousFrozen(lua_State* L) { lua_pushboolean(L, (D(L).state.cards.get(check_card(L, 1)).prev_flags & CF_FROZEN) != 0); return 1; }
int c_IsFrozen(lua_State* L) { lua_pushboolean(L, (D(L).state.cards.get(check_card(L, 1)).flags & CF_FROZEN) != 0); return 1; }
// c:HasNoMove(kind) → 정수 값에 kind 비트가 있는 EFFECT_NO_MOVE가 걸려 있는가(「バニッシュされない」 시그니인가 등)
int c_HasNoMove(lua_State* L) {
  lua_pushboolean(L, D(L).has_no_move(check_card(L, 1), static_cast<int32_t>(luaL_checkinteger(L, 2))));
  return 1;
}
int c_HasKeyword(lua_State* L) { lua_pushboolean(L, D(L).has_keyword(check_card(L, 1), check_u32(L, 2))); return 1; }
// 정수 목록을 Lua 표로
void push_ids(lua_State* L, const std::vector<uint32_t>& list) {
  lua_createtable(L, static_cast<int>(list.size()), 0);
  for (size_t i = 0; i < list.size(); ++i) {
    lua_pushinteger(L, list[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
}
// c:GetClasses() → 클래스 코드 목록(系統 << 16 | 種族. 좌우가 다 같아야 같은 클래스, WXDi-D01-012 FAQ 2)
int c_GetClasses(lua_State* L) {
  push_ids(L, D(L).classes_of(check_card(L, 1)));
  return 1;
}
int c_GetLrigTypes(lua_State* L) {
  push_ids(L, D(L).lrig_types_of(check_card(L, 1)));
  return 1;
}

// ── Duel ──

int d_Draw(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const uint32_t n = static_cast<uint32_t>(luaL_checkinteger(L, 2));
  const uint32_t reason = static_cast<uint32_t>(luaL_optinteger(L, 3, REASON_EFFECT));
  lua_pushinteger(L, d.draw(p, n, reason));
  return 1;
}

void push_group(lua_State* L, const std::vector<CardIdx>& cards);

// Duel.EnaCharge(p, n) → 에나에 놓인 카드
int d_EnaCharge(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const uint32_t n = static_cast<uint32_t>(luaL_checkinteger(L, 2));
  const ActCtx* ctx = d.chain.empty() ? nullptr : &d.chain.back();
  push_group(L, d.ena_charge(p, n, REASON_EFFECT, ctx ? ctx->player : p, ctx ? ctx->effect : kNoEffect));
  return 1;
}

// Duel.IsTeam(p, team) — 루리그 3체가 모두 그 팀인가
// Duel.SameTeam(p) — 루리그 3체가 같은 팀인가(「あなたの場にいるルリグ３体が同じチームの場合」)
int d_SameTeam(lua_State* L) {
  lua_pushboolean(L, D(L).same_team(check_player(L, 1)));
  return 1;
}
int d_IsTeam(lua_State* L) {
  lua_pushboolean(L, D(L).team_ok(check_player(L, 1), luaL_checkstring(L, 2)));
  return 1;
}

bool pass_filter(lua_State* L, int fidx, CardIdx c, int extra_from, int extra_to);

std::vector<CardIdx> cards_arg(lua_State* L, int i);
PlayerId reason_player(Duel& d);
EffectId reason_effect(Duel& d);

// Duel.SendToDeckTop(c) / Duel.SendToDeckPosition(c, n) — 「デッキの一番上」「デッキの上からＮ番目」
int d_SendToDeckPosition(lua_State* L) {
  Duel& d = D(L);
  const uint32_t n = static_cast<uint32_t>(luaL_optinteger(L, 2, 1));
  for (CardIdx c : cards_arg(L, 1))
    if (d.state.cards.get(c).zone != kNoZone)
      d.move_to_deck_position(c, n, REASON_EFFECT, reason_player(d), reason_effect(d));
  return 0;
}

// Duel.SendToDeckShuffle(g) — 「デッキに加えてシャッフルする」. 옮긴 카드가 없어도 섞는다(WDK09-001 FAQ 6)
int d_SendToDeckShuffle(lua_State* L) {
  Duel& d = D(L);
  std::vector<PlayerId> owners;
  for (CardIdx c : cards_arg(L, 1)) {
    const Card& card = d.state.cards.get(c);
    if (card.zone == kNoZone) continue;
    d.move_card(c, d.state.zones.find(card.owner, ZoneKind::MainDeck), REASON_EFFECT, reason_player(d), Pos::Top,
                reason_effect(d));
    owners.push_back(card.owner);
  }
  if (lua_isinteger(L, 2)) owners.push_back(static_cast<PlayerId>(lua_tointeger(L, 2)));
  std::sort(owners.begin(), owners.end());
  owners.erase(std::unique(owners.begin(), owners.end()), owners.end());
  for (PlayerId p : owners) d.state.shuffle(d.state.zones.find(p, ZoneKind::MainDeck));
  return 0;
}

// Duel.RevealCards(g) — 공개. 양쪽이 본다(덱 위 공개 뒤에는 그 자리에 뒷면으로 남는다. WDK09-001 FAQ 2).
// 패의 카드를 공개하면 패 주인마다 EVENT_REVEALED_FROM_HAND 한 번
int d_RevealCards(lua_State* L) {
  Duel& d = D(L);
  const auto cards = cards_arg(L, 1);
  d.reveal(cards);
  for (PlayerId p : {PlayerId{0}, PlayerId{1}}) {
    Event ev;
    ev.code = EVENT_REVEALED_FROM_HAND;
    ev.player = p;
    ev.reason = REASON_EFFECT;
    ev.reason_player = reason_player(d);
    ev.reason_effect = reason_effect(d);
    for (CardIdx c : cards)
      if ((d.location_of(c) & LOCATION_HAND) && d.state.cards.get(c).owner == p) ev.cards.push_back(c);
    if (!ev.cards.empty()) d.raise(ev);
  }
  return 0;
}

// Duel.MoveSigni(c, zone) — 같은 주인의 빈 시그니 존으로 옮긴다(같은 객체). WDK09-015 FAQ 3
// Duel.ChangeControl(c, zone) — 상대의 빈 시그니 존으로(같은 객체). 컨트롤러는 존의 주인이 된다. 공식 카드에는 없고 오리카용
int move_signi(lua_State* L, bool other_side) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const ZoneId z = check_zone(L, 2);
  const Card& card = d.state.cards.get(c);
  const Zone& zone = d.state.zones.get(z);
  // 치어 존 → 시그니 존은 된다(「配置し直す」. 용어집: チアゾーン 2)
  const bool ok = (d.location_of(c) & LOCATION_SZONE) && zone.kind == ZoneKind::Signi && !zone.absent &&
                  zone.cards.empty() && (zone.owner != d.state.zones.get(card.zone).owner) == other_side &&
                  !d.zone_locked(c, z, zone.owner);
  const bool from_signi = (d.location_of(c) & LOCATION_SIGNI) != 0;
  const bool moved = ok && d.move_card(c, z, REASON_EFFECT, reason_player(d), Pos::Top, reason_effect(d));
  // 「効果によって他のシグニゾーンに移動したとき」(WX20-054 FAQ). 치어 존에서 온 것은 시그니 존 사이의 이동이 아니다
  if (moved && from_signi) {
    Event ev;
    ev.code = EVENT_SIGNI_MOVED;
    ev.cards = {c};
    ev.player = d.state.cards.get(c).controller;
    ev.reason = REASON_EFFECT;
    ev.reason_player = reason_player(d);
    ev.reason_effect = reason_effect(d);
    d.raise(ev);
  }
  lua_pushboolean(L, moved);
  return 1;
}
int d_MoveSigni(lua_State* L) { return move_signi(L, false); }
int d_ChangeControl(lua_State* L) { return move_signi(L, true); }

// Duel.Flip(c, cid) — 「このルリグを裏返す」: 양면 카드 c가 다른 면 cid가 된다(뒷면 cid는 스크립트가 안다). 됐으면 true
int d_Flip(lua_State* L) {
  Duel& d = D(L);
  lua_pushboolean(L, d.flip(check_card(L, 1), static_cast<Cid>(luaL_checkinteger(L, 2)), reason_player(d)));
  return 1;
}

// Duel.BecomeCopy(c, cid, reset) — 「…と同じカードになる」: c가 cid의 카드가 된다(이름·색·레벨·파워·클래스·텍스트. 인쇄된 능력도).
// 그 카드에 걸려 있던 수정·얻은 능력은 이어받지 않는다(WXK04-005 FAQ 7). reset 없으면 계속
int d_BecomeCopy(lua_State* L) {
  Duel& d = D(L);
  d.become_copy(check_card(L, 1), static_cast<Cid>(luaL_checkinteger(L, 2)), reason_player(d),
                static_cast<uint32_t>(luaL_optinteger(L, 3, 0)));
  return 0;
}

// Duel.Cheer(c) — 「このシグニをチアガールにする」: 시그니 존의 시그니를 그 컨트롤러의 빈 치어 존으로(같은 객체.
// 장을 떠나지도 새로 나오지도 않는다. 용어집: チアゾーン 2, FAQ). 옮겼으면 true
int d_Cheer(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const Card& card = d.state.cards.get(c);
  bool ok = (d.location_of(c) & LOCATION_SIGNI) && card.host == kNoCard;
  const ZoneId z = ok ? d.state.zones.find(d.state.zones.get(card.zone).owner, ZoneKind::Cheer) : kNoZone;
  ok = ok && z != kNoZone && !d.state.zones.get(z).absent && d.state.zones.get(z).cards.empty();
  lua_pushboolean(L, ok && d.move_card(c, z, REASON_EFFECT, reason_player(d), Pos::Top, reason_effect(d)));
  return 1;
}

// Duel.GetAttackZone() — 지금 어택이 정면 대신 어택한 존(치어 존의 시그니·「正面以外のシグニゾーンにアタック」). 없으면 nil
int d_GetAttackZone(lua_State* L) {
  const ZoneId z = D(L).attack_target_;
  if (z == kNoZone) lua_pushnil(L); else lua_pushinteger(L, z);
  return 1;
}

// Duel.AnnounceNumber(p, lo, hi) → 선언한 숫자
int d_AnnounceNumber(lua_State* L) {
  Duel& d = D(L);
  Request r;
  r.type = ReqType::SelectOption;
  r.player = check_player(L, 1);
  r.hint = HINT_DECLARE;
  const lua_Integer lo = luaL_checkinteger(L, 2), hi = luaL_checkinteger(L, 3);
  luaL_argcheck(L, lo >= 0 && lo <= hi && hi - lo <= 1000, 3, "선언할 수 있는 숫자가 없음");
  for (lua_Integer v = lo; v <= hi; ++v) r.options.push_back(static_cast<uint32_t>(v));
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    lua_pushinteger(T, res.picks[0]);
    return 1;
  };
  return lua_yield(L, 0);
}

// Duel.SelectPile(p, a, b) → 0·1: 두 묶음(a장·b장) 중 하나를 고른다. 장수는 보인다(「どちらかの束を選び」 WX25-P2-022)
int d_SelectPile(lua_State* L) {
  Duel& d = D(L);
  Request r;
  r.type = ReqType::SelectOption;
  r.player = check_player(L, 1);
  r.hint = HINT_PILE;
  r.options = {static_cast<uint32_t>(luaL_checkinteger(L, 2)) * 2, static_cast<uint32_t>(luaL_checkinteger(L, 3)) * 2 + 1};
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    lua_pushinteger(T, res.picks[0] & 1);
    return 1;
  };
  return lua_yield(L, 0);
}

// Duel.SelectOrder(p, g) → p가 정한 순서의 묶음(「置く順番は対戦相手が選ぶ」)
int d_SelectOrder(lua_State* L) {
  Duel& d = D(L);
  const auto cards = cards_arg(L, 2);
  if (cards.size() <= 1) {
    push_group(L, cards);
    return 1;
  }
  Request r;
  r.type = ReqType::SelectCards;
  r.player = check_player(L, 1);
  r.hint = HINT_ORDER;
  r.options.assign(cards.begin(), cards.end());
  r.min = r.max = static_cast<uint32_t>(cards.size());
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    push_group(T, std::vector<CardIdx>(res.picks.begin(), res.picks.end()));
    return 1;
  };
  return lua_yield(L, 0);
}

int d_GetDeckMovedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].opp_to_deck_this_turn);
  return 1;
}

int d_GetCoin(lua_State* L) { lua_pushinteger(L, D(L).players[check_player(L, 1)].coins); return 1; }
// Duel.HasGainedCoin(p) — 이 게임에 p가 《コインアイコン》을 얻은 적이 있는가
int d_HasGainedCoin(lua_State* L) {
  lua_pushboolean(L, D(L).players[check_player(L, 1)].coin_gained_game);
  return 1;
}
// Duel.PayCoin(p, n) — 처리 중에 「《コインアイコン》を支払ってもよい」: 가진 코인이 n장 이상이면 내고 true
int d_PayCoin(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const auto n = static_cast<uint32_t>(luaL_checkinteger(L, 2));
  const bool ok = d.coins_for(p, d.chain.empty() ? kNoCard : d.chain.back().card) >= n && d.pay_coin(p, n);
  lua_pushboolean(L, ok);
  return 1;
}
int d_AddCoin(lua_State* L) {
  D(L).gain_coin(check_player(L, 1), static_cast<int32_t>(luaL_checkinteger(L, 2)));
  return 0;
}
// 「登録者数をN万人得る」: Duel.AddSubscribers(p, N) / 「…万人を達成している」: Duel.GetSubscribers(p) >= N (용어집: 登録者数)
// Duel.Lose(p): 「…はゲームに敗北する」
int d_Lose(lua_State* L) {
  D(L).lose_request = check_player(L, 1);
  return 0;
}
// Duel.GetMovedByOpp(p): 이 턴에 상대 효과로 옮겨진 것 비트(1 장의 시그니가 떠남, 2 에나→트래시, 4 패→트래시)
int d_GetMovedByOpp(lua_State* L) { lua_pushinteger(L, D(L).players[check_player(L, 1)].moved_by_opp_this_turn); return 1; }
// Duel.GetGrowCount(p) — 이 턴에 p의 루리그가 그로우한 횟수
int d_GetGrowCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].grows_this_turn);
  return 1;
}
// Duel.GetDeckTrashedCount(p) — 이 턴에 p의 덱에서 트래시에 놓인 카드 수(코스트 포함)
int d_GetDeckTrashedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].deck_trashed_this_turn);
  return 1;
}
// Duel.GetEnaTrashedByOpp(p) — 이 턴에 상대 효과로 p의 에나 존에서 트래시에 놓인 카드 수(「あなたの効果によって対戦相手のエナゾーンからカードが２枚以上」)
int d_GetEnaTrashedByOpp(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].ena_trashed_by_opp);
  return 1;
}
// Duel.FireTrigger(c, desc): 그 【自】 능력을 조건을 채운 것으로 발동시킨다
int d_FireTrigger(lua_State* L) {
  lua_pushboolean(L, D(L).fire_trigger(check_card(L, 1), static_cast<uint32_t>(luaL_checkinteger(L, 2))));
  return 1;
}
// Duel.GainLayer(c, src, index, reset) — 「それの《レイヤーアイコン》能力１つを得る」(index 0이면 레이어 능력 전부)
int d_GainLayer(lua_State* L) {
  D(L).gain_layer(check_card(L, 1), check_card(L, 2), static_cast<uint32_t>(luaL_optinteger(L, 3, 0)),
                  static_cast<uint32_t>(luaL_optinteger(L, 4, 0)));
  return 0;
}
// Duel.GainAbilities(c, cid): c가 cid 카드의 【常】【自】【起】 능력을 얻는다
int d_GainAbilities(lua_State* L) {
  D(L).gain_abilities(check_card(L, 1), static_cast<Cid>(luaL_checkinteger(L, 2)));
  return 0;
}
// Duel.RemoveZone(z) / Duel.RestoreZone(z): 시그니 존을 없앤다(위의 카드는 트래시) / 되살린다
int d_RemoveZone(lua_State* L) {
  Duel& d = D(L);
  d.remove_zone(check_zone(L, 1), reason_player(d), reason_effect(d));
  return 0;
}
int d_RestoreZone(lua_State* L) {
  D(L).restore_zone(check_zone(L, 1));
  return 0;
}
// Duel.GainBarrier(p, kind, n) — 「【シグニバリア】(kind 0)·【ルリグバリア】(kind 1)をＮ つ得る」(n이 음수면 「失う」) · Duel.GetBarrier(p, kind)
int d_GainBarrier(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const lua_Integer k = luaL_checkinteger(L, 2), n = luaL_optinteger(L, 3, 1);
  if (n > 0) d.gain_barrier(p, static_cast<int>(k), static_cast<uint32_t>(n));
  if (n < 0) d.lose_barrier(p, static_cast<int>(k), static_cast<uint32_t>(-n));
  return 0;
}
int d_GetBarrier(lua_State* L) {
  const lua_Integer k = luaL_checkinteger(L, 2);
  lua_pushinteger(L, (k >= 0 && k <= 2) ? D(L).players[check_player(L, 1)].barriers[k] : 0);
  return 1;
}
// Duel.PlaceLimitUpper(p) — 「ルリグゾーンに【リミットアッパー】１つを置く」(1개까지. 놓았으면 true) · Duel.HasLimitUpper(p)
int d_PlaceLimitUpper(lua_State* L) {
  Duel& d = D(L);
  bool& u = d.players[check_player(L, 1)].limit_upper;
  lua_pushboolean(L, !u);
  u = true;
  return 1;
}
// Duel.GainBond(p, {cid, ...} | cid) — 「好きな生徒１人との絆を獲得する」: 후보 중 카드명 하나를 선언해(정수면 바로) 그 絆을 얻는다(공개, 잃지 않는다).
// 이미 있는 이름이면 그대로. 선언한 cid(후보가 없으면 nil) · Duel.GetBonds(p) — 얻은 카드명 cid 표
int d_GainBond(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  if (lua_isinteger(L, 2)) {
    const Cid cid = static_cast<Cid>(lua_tointeger(L, 2));
    if (!d.has_data(cid)) {
      lua_pushnil(L);
      return 1;
    }
    d.gain_bond(p, cid);
    lua_pushinteger(L, cid);
    return 1;
  }
  Request r;
  r.type = ReqType::SelectOption;
  r.player = p;
  r.hint = HINT_BOND;
  luaL_checktype(L, 2, LUA_TTABLE);
  for (lua_Integer i = 1, n = luaL_len(L, 2); i <= n; ++i) {
    lua_geti(L, 2, i);
    const uint32_t cid = static_cast<uint32_t>(luaL_checkinteger(L, -1));
    lua_pop(L, 1);
    if (d.has_data(cid) && std::find(r.options.begin(), r.options.end(), cid) == r.options.end()) r.options.push_back(cid);
  }
  if (r.options.empty()) {
    lua_pushnil(L);
    return 1;
  }
  d.lua_request = std::move(r);
  d.lua_reply = [&d, p](lua_State* T, const Response& res) {
    const Cid cid = res.picks[0];
    d.gain_bond(p, cid);
    lua_pushinteger(T, cid);
    return 1;
  };
  return lua_yield(L, 0);
}
int d_GetBonds(lua_State* L) {
  const auto& b = D(L).players[check_player(L, 1)].bonds;
  lua_createtable(L, static_cast<int>(b.size()), 0);
  for (size_t i = 0; i < b.size(); ++i) {
    lua_pushinteger(L, b[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  return 1;
}
int d_HasLimitUpper(lua_State* L) { lua_pushboolean(L, D(L).players[check_player(L, 1)].limit_upper); return 1; }
int d_GetSubscribers(lua_State* L) { lua_pushinteger(L, D(L).players[check_player(L, 1)].subscribers); return 1; }
int d_AddSubscribers(lua_State* L) {
  const lua_Integer n = luaL_checkinteger(L, 2);
  if (n > 0) D(L).gain_subscribers(check_player(L, 1), static_cast<uint32_t>(n));
  return 0;
}
// 플레이어 카운터(오리카용): 종류 번호는 스크립트가 정한다(<팩>_constant.lua). 0 아래로는 내려가지 않는다
int d_GetPlayerCounter(lua_State* L) {
  const auto& m = D(L).players[check_player(L, 1)].counters;
  const auto it = m.find(static_cast<uint32_t>(luaL_checkinteger(L, 2)));
  lua_pushinteger(L, it == m.end() ? 0 : it->second);
  return 1;
}
int d_AddPlayerCounter(lua_State* L) {
  int32_t& v = D(L).players[check_player(L, 1)].counters[static_cast<uint32_t>(luaL_checkinteger(L, 2))];
  v = std::max<int32_t>(0, v + static_cast<int32_t>(luaL_checkinteger(L, 3)));
  return 0;
}
int d_HasGate(lua_State* L) { lua_pushboolean(L, D(L).state.zones.get(check_zone(L, 1)).gate); return 1; }
int d_PlaceGate(lua_State* L) { lua_pushboolean(L, D(L).place_gate(check_zone(L, 1))); return 1; }
// 【ウィルス】: Duel.HasVirus(z), Duel.PlaceVirus(z) → 놓았나, Duel.RemoveVirus(z) → 치웠나(EVENT_VIRUS_REMOVED)
// Duel.BloodArm(host, card) → card를 장의 시그니 host 밑에 놓아 血晶武装状態로. 같은 이름 시그니만(용어집: 血晶武装)
int d_BloodArm(lua_State* L) {
  Duel& d = D(L);
  const CardIdx host = check_card(L, 1), from = check_card(L, 2);
  const bool ok = (d.location_of(host) & LOCATION_SIGNI) && host != from && (d.type_of(from) & TYPE_SIGNI) &&
                  d.same_name(host, from);
  if (ok) d.blood_arm(host, from, d.chain.empty() ? d.turn_player : d.chain.back().player);
  lua_pushboolean(L, ok);
  return 1;
}
int d_HasVirus(lua_State* L) { lua_pushboolean(L, D(L).state.zones.get(check_zone(L, 1)).virus); return 1; }
int d_PlaceHastur(lua_State* L) { lua_pushboolean(L, D(L).place_hastur(check_zone(L, 1))); return 1; }
int d_GetHastur(lua_State* L) { lua_pushinteger(L, D(L).state.zones.get(check_zone(L, 1)).hastur); return 1; }
// Duel.Awaken(c) — 「このシグニは覚醒する」: 장의 앞면 시그니를 覚醒状態로. 이미 그 상태면 false
int d_Awaken(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const Card& card = d.state.cards.get(c);
  // 둘째 인자가 true면 「ターン終了時まで」. 그 상태에서 다시 그냥 覚醒하면 계속된다
  const bool eot = lua_toboolean(L, 2);
  const bool field = (d.location_of(c) & LOCATION_SZONE) && card.face_up;
  if (field && !eot && (card.flags & CF_AWAKE_EOT)) {
    d.set_flags(c, card.flags & ~CF_AWAKE_EOT);
    lua_pushboolean(L, true);
    return 1;
  }
  const bool ok = field && !(card.flags & CF_AWAKE);
  if (ok) d.set_flags(c, card.flags | CF_AWAKE | (eot ? CF_AWAKE_EOT : 0u));
  lua_pushboolean(L, ok);
  return 1;
}
int c_IsAwakened(lua_State* L) { lua_pushboolean(L, (D(L).state.cards.get(check_card(L, 1)).flags & CF_AWAKE) != 0); return 1; }
int d_PlaceVirus(lua_State* L) { lua_pushboolean(L, D(L).place_virus(check_zone(L, 1))); return 1; }
int d_RemoveVirus(lua_State* L) {
  Duel& d = D(L);
  const PlayerId rp = d.chain.empty() ? d.turn_player : d.chain.back().player;
  lua_pushboolean(L, d.remove_virus(check_zone(L, 1), rp));
  return 1;
}
// Duel.GetSigniZones(p) → 시그니 존 번호 목록(지워진 존 제외)
int d_GetSigniZones(lua_State* L) {
  Duel& d = D(L);
  const auto zones = d.state.zones.zones_of(check_player(L, 1), ZoneKind::Signi);
  lua_createtable(L, static_cast<int>(zones.size()), 0);
  for (size_t i = 0; i < zones.size(); ++i) {
    lua_pushinteger(L, zones[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  return 1;
}
// Duel.SelectZone(sel, {zone, ...}) → 고른 존 번호. 후보가 없으면 nil
int d_SelectZone(lua_State* L) {
  Duel& d = D(L);
  luaL_checktype(L, 2, LUA_TTABLE);
  Request r;
  r.type = ReqType::SelectOption;
  r.player = check_player(L, 1);
  r.hint = HINT_ZONE;
  for (lua_Integer i = 1; lua_rawgeti(L, 2, i) == LUA_TNUMBER; ++i) {
    r.options.push_back(static_cast<uint32_t>(lua_tointeger(L, -1)));
    lua_pop(L, 1);
  }
  lua_pop(L, 1);
  if (r.options.empty()) {
    lua_pushnil(L);
    return 1;
  }
  r.cancelable = !d.chain.empty() && d.chain.back().cancelable;
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    Duel& dd = D(T);
    if (!dd.chain.empty() && res.picks[0] < 64) dd.chain.back().zone_picks |= uint64_t{1} << res.picks[0];
    lua_pushinteger(T, res.picks[0]);
    return 1;
  };
  return lua_yield(L, 0);
}

// Duel.SetSelectCheck(f) — 다음 선택 요청의 추가 검증 f(g) → bool(propose → validate).
// 예: 「それぞれ異なるクラスを持つ３体」
int d_SetSelectCheck(lua_State* L) {
  Duel& d = D(L);
  luaL_checktype(L, 1, LUA_TFUNCTION);
  if (d.select_check_ref) luaL_unref(L, LUA_REGISTRYINDEX, d.select_check_ref);
  lua_pushvalue(L, 1);
  d.select_check_ref = luaL_ref(L, LUA_REGISTRYINDEX);
  return 0;
}

// 후보가 없어 요청을 내지 않을 때도 걸어 둔 검증은 이 선택에서 쓴 것으로 버린다(다음 선택으로 새지 않게)
void drop_select_check(Duel& d) {
  if (d.select_check_ref) luaL_unref(d.lua(), LUA_REGISTRYINDEX, std::exchange(d.select_check_ref, 0));
}

// 검증을 통과하는 min~max장 조합이 있는가. 조합이 너무 많으면 있다고 본다
bool has_valid_pick(const Request& r) {
  constexpr int kMaxChecks = 5000;
  const size_t n = r.options.size();
  int checks = 0;
  Retry why;
  for (size_t k = std::max<uint32_t>(r.min, 1); k <= std::min<size_t>(r.max, n); ++k) {
    std::vector<bool> sel(n, false);
    std::fill(sel.begin(), sel.begin() + static_cast<std::ptrdiff_t>(k), true);
    do {
      if (++checks > kMaxChecks) return true;
      std::vector<uint32_t> picks;
      for (size_t i = 0; i < n; ++i)
        if (sel[i]) picks.push_back(r.options[i]);
      if (r.check(picks, why)) return true;
    } while (std::prev_permutation(sel.begin(), sel.end()));
  }
  return false;
}

// 걸어 둔 검증 함수를 요청에 붙인다. 요청이 없어질 때 참조를 푼다.
// 검증을 통과하는 조합(0장 포함)이 하나도 없으면 false: 묻지 않고 빈 선택으로 한다
// (할 수 없는 선택은 하지 않는다. WXK11-023 FAQ 4 「２枚を対象とすることができない場合は１枚も加えることはできません」)
bool attach_select_check(Duel& d, Request& r) {
  if (!d.select_check_ref) return true;
  lua_State* main = d.lua();
  auto ref = std::shared_ptr<int>(new int(std::exchange(d.select_check_ref, 0)), [main](int* p) {
    luaL_unref(main, LUA_REGISTRYINDEX, *p);
    delete p;
  });
  r.check = [&d, ref](const std::vector<uint32_t>& picks, Retry& why) {
    lua_State* L = d.lua();
    lua_rawgeti(L, LUA_REGISTRYINDEX, *ref);
    push_group(L, std::vector<CardIdx>(picks.begin(), picks.end()));
    if (lua_pcall(L, 1, 1, 0) != LUA_OK) {
      d.log(std::string("선택 검증 오류: ") + lua_tostring(L, -1));
      lua_pop(L, 1);
      why = {WX_RETRY_CHECK_ERROR};
      return false;
    }
    const bool ok = lua_toboolean(L, -1);
    lua_pop(L, 1);
    if (!ok) why = {WX_RETRY_CHECK};
    return ok;
  };
  // 0장도 검증한다(「レベルの合計が…と同じになるように好きな数」은 빈 선택이 맞지 않을 수 있다, WXDi-P14-027)
  Retry why;
  return (r.min == 0 && r.check({}, why)) || has_valid_pick(r);
}

// 카드 하나 또는 Group(카드 표)
std::vector<CardIdx> cards_arg(lua_State* L, int i) {
  std::vector<CardIdx> out;
  if (lua_isuserdata(L, i)) {
    out.push_back(check_card(L, i));
  } else if (lua_istable(L, i)) {
    for (lua_Integer k = 1; lua_rawgeti(L, i, k) != LUA_TNIL; ++k) {
      out.push_back(check_card(L, -1));
      lua_pop(L, 1);
    }
    lua_pop(L, 1);
  }
  return out;
}

// 지금 처리 중인 사용·발동의 플레이어와 효과(이동 이유)
PlayerId reason_player(Duel& d) { return d.chain.empty() ? d.turn_player : d.chain.back().player; }
EffectId reason_effect(Duel& d) { return d.chain.empty() ? kNoEffect : d.chain.back().effect; }

int move_to(lua_State* L, ZoneKind kind, Pos pos = Pos::Top) {
  Duel& d = D(L);
  const uint32_t reason = static_cast<uint32_t>(luaL_optinteger(L, 2, REASON_EFFECT));
  int n = 0;
  for (CardIdx c : cards_arg(L, 1)) {
    const Card& card = d.state.cards.get(c);
    if (card.zone == kNoZone) continue;
    if (d.move_card(c, d.state.zones.find(card.owner, kind), reason, reason_player(d), pos, reason_effect(d))) ++n;
  }
  lua_pushinteger(L, n);
  return 1;
}

// Duel.SendToTrash / SendToHand / SendToEna(c 또는 g, reason) → 옮긴 장수. 카드는 주인의 존으로
int d_SendToTrash(lua_State* L) { return move_to(L, ZoneKind::Trash); }
int d_SendToHand(lua_State* L) { return move_to(L, ZoneKind::Hand); }
int d_SendToEna(lua_State* L) { return move_to(L, ZoneKind::Ena); }
// Duel.SendToLrigTrash(c 또는 g, reason) — 루리그 트래시로(키를 코스트로 놓기 등. WDK-F03-09)
int d_SendToLrigTrash(lua_State* L) { return move_to(L, ZoneKind::LrigTrash); }

// Duel.SendToLrigDeck(c 또는 g) — 루리그 덱으로(「アーツ…をルリグデッキに加える」)
int d_SendToLrigDeck(lua_State* L) { return move_to(L, ZoneKind::LrigDeck); }
// Duel.ReturnLrig(c) — 「それをルリグデッキに戻す。（下のカードは場に残す）」(WXDi-P02-030): 아래 카드 중 맨 위 루리그가 그 존의 루리그가 된다.
// 돌려보냈으면 true
int d_ReturnLrig(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const ZoneId z = d.state.cards.get(c).zone;
  if (z == kNoZone || !(d.location_of(c) & (LOCATION_LRIG | LOCATION_ASSIST))) {
    lua_pushboolean(L, false);
    return 1;
  }
  const std::vector<CardIdx> under = d.state.cards.get(c).under;  // 아래부터
  const bool ok = d.move_card(c, d.state.zones.find(d.state.cards.get(c).owner, ZoneKind::LrigDeck), REASON_EFFECT,
                              reason_player(d), Pos::Top, reason_effect(d));
  if (ok) {
    auto left = [&](CardIdx u) { return d.state.cards.get(u).zone == z && d.state.is_leftover(u); };
    CardIdx top = kNoCard;
    for (CardIdx u : under)
      if (left(u) && (d.data(d.state.cards.get(u).cid).type & (TYPE_LRIG | TYPE_ASSIST_LRIG))) top = u;
    if (top != kNoCard) {
      d.state.move(top, z, Pos::Top);
      for (CardIdx u : under)
        if (u != top && left(u)) d.state.put_under(u, top);
    }
  }
  lua_pushboolean(L, ok);
  return 1;
}
// Duel.SendToCheck(c) — 「チェックゾーンに置き」(WXK07-018). 그 뒤 PutOnField로 다시 낸다
int d_SendToCheck(lua_State* L) { return move_to(L, ZoneKind::Check); }
// Duel.RaiseEvent(code, c 또는 g, p) — 스크립트 정의 이벤트(EVENT_CUSTOM+n). 「このシグニに《改造素材》が使用されたとき」(WXK09-047)
int d_RaiseEvent(lua_State* L) {
  Duel& d = D(L);
  Event ev;
  ev.code = check_u32(L, 1);
  if (!lua_isnoneornil(L, 2)) ev.cards = cards_arg(L, 2);
  ev.player = lua_isnoneornil(L, 3) ? reason_player(d) : check_player(L, 3);
  ev.reason_effect = reason_effect(d);
  ev.reason = REASON_EFFECT;
  ev.reason_player = reason_player(d);
  d.raise(ev);
  return 0;
}

// Duel.PutUnder(host, c 또는 g) — 장의 카드 아래에 놓는다(순서대로, 마지막이 맨 위)
int d_PutUnder(lua_State* L) {
  Duel& d = D(L);
  const CardIdx host = check_card(L, 1);
  if (!(d.location_of(host) & LOCATION_FIELD)) return 0;
  Event ev;
  for (CardIdx c : cards_arg(L, 2))
    if (c != host) {
      d.state.put_under(c, host);
      ev.cards.push_back(c);
    }
  if (ev.cards.empty()) return 0;
  ev.code = EVENT_PUT_UNDER;
  ev.player = d.state.cards.get(host).controller;
  ev.reason_effect = reason_effect(d);
  ev.reason = REASON_EFFECT;
  ev.reason_player = reason_player(d);
  d.raise(ev);
  return 0;
}

// Duel.GetReasonCard() — 지금 처리 중인 효과를 낸 카드(「…の効果によってしか新たに場に出せない」 WXDi-P11-050). 없으면 nil
// Duel.GetChainPlayer() → 지금 처리 중인 효과의 플레이어. 처리 중인 효과가 없으면 nil(「あなたの能力か効果によって…参照する場合」 WXDi-P05-004)
int d_GetChainPlayer(lua_State* L) {
  Duel& d = D(L);
  if (d.chain.empty() || d.chain.back().player > 1) lua_pushnil(L);
  else lua_pushinteger(L, d.chain.back().player);
  return 1;
}
int d_GetReasonCard(lua_State* L) {
  Duel& d = D(L);
  const Effect* re = d.effects.get(reason_effect(d));
  if (re && d.chain.back().as_card != kNoCard) push_card(L, d.chain.back().as_card);
  else push_card(L, !re ? kNoCard : (re->type & kActionTypes) || re->printed ? re->handler : re->owner_card);
  return 1;
}
// Duel.UseAs(c) — 지금 처리 중인 효과를 c의 효과로 다룬다(【シャドウ】·「効果を受けない」·Duel.GetReasonCard). nil이면 원래대로.
// 「あなたのセンタールリグはそのカードの【歌のカケラ】を使用する」(WX26-CP1-101 FAQ 2)
int d_UseAs(lua_State* L) {
  Duel& d = D(L);
  if (!d.chain.empty()) d.chain.back().as_card = lua_isnoneornil(L, 1) ? kNoCard : check_card(L, 1);
  return 0;
}

// Duel.SendToDeckBottom(g, shuffle) — 「（シャッフルして）デッキの一番下に置く」
int d_SendToDeckBottom(lua_State* L) {
  Duel& d = D(L);
  const auto cards = cards_arg(L, 1);
  const bool shuffle = lua_toboolean(L, 2);
  size_t moved[2] = {0, 0};
  for (CardIdx c : cards) {
    const Card& card = d.state.cards.get(c);
    if (card.zone == kNoZone) continue;
    if (d.move_card(c, d.state.zones.find(card.owner, ZoneKind::MainDeck), REASON_EFFECT, reason_player(d), Pos::Bottom,
                    reason_effect(d)))
      ++moved[card.owner & 1];
  }
  // 고른 순서대로 옮긴 뒤 그 묶음만 섞는다. 옮기는 메시지에서 섞은 순서를 알 수 없게 번호도 새로 준다
  if (shuffle)
    for (PlayerId p : {PlayerId{0}, PlayerId{1}})
      d.state.shuffle_bottom(d.state.zones.find(p, ZoneKind::MainDeck), moved[p]);
  lua_pushinteger(L, static_cast<lua_Integer>(cards.size()));
  return 1;
}

// Duel.Down(c) / Duel.Freeze(c) — 장의 시그니·루리그(용어집: ダウン, 凍結). 凍結은 다운하지 않는다
bool unaffected(Duel& d, CardIdx c) {  // 지금 처리 중인 효과를 받지 않는가
  const Effect* src = d.effects.get(reason_effect(d));
  return src && d.immune(c, *src);
}
int set_flag(lua_State* L, uint32_t flag) {
  Duel& d = D(L);
  for (CardIdx c : cards_arg(L, 1))
    if ((d.location_of(c) & LOCATION_FIELD) && !unaffected(d, c)) {
      const bool was = d.state.cards.get(c).flags & flag;
      d.set_flags(c, d.state.cards.get(c).flags | flag);
      if (!d.chain.empty()) d.note_arts_hit(c, d.chain.back().effect);
      if (flag == CF_FROZEN && !was) {
        Event ev;
        ev.code = EVENT_FROZEN;
        ev.cards = {c};
        ev.player = d.state.cards.get(c).controller;
        ev.reason_player = reason_player(d);
        d.raise(ev);
      }
    }
  return 0;
}
// Duel.Up(c 또는 g) — 업한다. 동결 상태여도(WD13-012 FAQ)
int d_Up(lua_State* L) {
  Duel& d = D(L);
  for (CardIdx c : cards_arg(L, 1))
    if ((d.location_of(c) & LOCATION_FIELD) && !unaffected(d, c) && !d.no_up_by_effect(c)) {
      if (d.state.cards.get(c).flags & CF_DOWN) d.state.cards.get(c).effect_up_turn = d.turn_count + 1;
      d.set_flags(c, d.state.cards.get(c).flags & ~CF_DOWN);
      if (!d.chain.empty()) d.note_arts_hit(c, d.chain.back().effect);
    }
  return 0;
}
// Duel.Down(c 또는 g, reason) — 다운한다. 코스트가 아니면(reason에 REASON_COST가 없으면) 다운된 카드마다 EVENT_DOWN
int d_Down(lua_State* L) {
  Duel& d = D(L);
  const uint32_t reason = static_cast<uint32_t>(luaL_optinteger(L, 2, REASON_EFFECT));
  for (CardIdx c : cards_arg(L, 1)) {
    if (!(d.location_of(c) & LOCATION_FIELD) || unaffected(d, c) || (d.state.cards.get(c).flags & CF_DOWN)) continue;
    // 「対戦相手の効果によってダウンしない」(WX13-029)
    if (!(reason & REASON_COST) && reason_player(d) != d.state.cards.get(c).controller && d.has_keyword(c, EFFECT_NO_DOWN_BY_OPP)) continue;
    d.set_flags(c, d.state.cards.get(c).flags | CF_DOWN);
    d.note_down(c);
    if (d.phase == PHASE_MAIN) d.down_log_[d.state.cards.get(c).controller].push_back(c);
    if (!(reason & REASON_COST) && !d.chain.empty()) d.note_arts_hit(c, d.chain.back().effect);
    // 코스트로 다운해도 EVENT_DOWN은 난다. 효과에 의한 것인지는 r(REASON_COST가 없는가)로 본다(WX05-040 FAQ 3)
    Event ev;
    ev.code = EVENT_DOWN;
    ev.cards = {c};
    ev.player = d.state.cards.get(c).controller;
    ev.reason = reason;
    ev.reason_player = reason_player(d);
    ev.reason_effect = reason_effect(d);
    d.raise(ev);
  }
  return 0;
}
int d_Freeze(lua_State* L) { return set_flag(L, CF_FROZEN); }

// Duel.GetDecktopGroup(p, n) → 덱 위 n장(맨 위가 첫째)
int d_GetDecktopGroup(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const auto& deck = d.state.zones.get(d.state.zones.find(p, ZoneKind::MainDeck)).cards;
  const size_t n = std::min<size_t>(deck.size(), check_count(L, 2));
  push_group(L, std::vector<CardIdx>(deck.rbegin(), deck.rbegin() + static_cast<std::ptrdiff_t>(n)));
  return 1;
}

// Duel.ConfirmCards(p, c 또는 g) — 그 플레이어가 본다(「見る」)
int d_ConfirmCards(lua_State* L) {
  D(L).confirm(check_player(L, 1), cards_arg(L, 2));
  return 0;
}

// Duel.GetLifetopGroup(p, n) — 라이프 클로스 위 n장(맨 위가 첫째)
int d_GetLifetopGroup(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const auto& life = d.state.zones.get(d.state.zones.find(p, ZoneKind::LifeCloth)).cards;
  const size_t n = std::min<size_t>(life.size(), check_count(L, 2));
  push_group(L, std::vector<CardIdx>(life.rbegin(), life.rbegin() + static_cast<std::ptrdiff_t>(n)));
  return 1;
}

// Duel.SendToLife(c 또는 g, reason) — 주인의 라이프 클로스 맨 위에. 밖에서 왔으면 카드마다 EVENT_LIFE_ADDED
int d_SendToLife(lua_State* L) { return move_to(L, ZoneKind::LifeCloth); }

// Duel.Crush(p, n, refill) — 효과로 라이프 클로스 n장 크러시. 크러시한 묶음.
// refill이면 그 카드가 에나로 갈 때 대신 트래시 + 덱 위 1장을 라이프 클로스에(WD06-009)
// Duel.SetBurstCost(c, cost, p) — 크러시된 c의 라이프 버스트에 p가 내는 코스트를 붙인다.
//   p가 c의 주인: 「対戦相手が《無》を支払わないかぎり、そのカードのライフバーストは発動しない」(WXDi-P12-047). 내야 발동한다(겹치면 더한다)
//   p가 상대: 「…ライフバーストを使用することを選んだ場合、《無》《無》を支払ってもよい。そうした場合、発動しない」(WXDi-P06-001)
int d_SetBurstCost(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const std::string cost = luaL_checkstring(L, 2);
  const PlayerId p = check_player(L, 3);
  if (p == d.state.cards.get(c).owner) d.burst_tax_[c] += cost;
  else d.burst_veto_[c] = {p, cost};
  return 0;
}
int d_Crush(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const uint32_t n = static_cast<uint32_t>(luaL_checkinteger(L, 2));
  const bool refill = lua_toboolean(L, 3);
  const size_t before = d.crushed_list().size();
  // 크러시한 카드 = 효과를 가진 카드. 장 밖이어도(시그니의 라이프 버스트도 「シグニによって」. WXDi-P12-030 FAQ 1, 사용자 결정 2026-12-14)
  const Effect* re = d.effects.get(reason_effect(d));
  d.crush(p, n, reason_player(d), false, re ? re->handler : kNoCard);
  std::vector<CardIdx> out(d.crushed_list().begin() + static_cast<std::ptrdiff_t>(before), d.crushed_list().end());
  // 4번째 인자: 「この効果でクラッシュされたカードのライフバーストは発動しない」(WX05-032)
  if (lua_toboolean(L, 4)) d.no_burst_.insert(d.no_burst_.end(), out.begin(), out.end());
  if (refill)
    for (CardIdx c : out) d.state.cards.get(c).flags |= CF_CRUSH_REFILL;
  push_group(L, out);
  return 1;
}

// 선택 요청. 응답은 lua_reply가 Lua 값으로 바꿔 돌려준다(코루틴 yield)
int request_cards(lua_State* L, PlayerId sel, uint32_t hint, const std::vector<CardIdx>& cands, uint32_t mn,
                  uint32_t mx) {
  Duel& d = D(L);
  if (cands.empty()) {
    drop_select_check(d);
    push_group(L, {});
    return 1;
  }
  Request r;
  r.type = ReqType::SelectCards;
  r.player = sel;
  r.hint = hint;
  r.options.assign(cands.begin(), cands.end());
  r.min = std::min<uint32_t>(mn, static_cast<uint32_t>(cands.size()));
  r.max = std::max(r.min, std::min<uint32_t>(mx, static_cast<uint32_t>(cands.size())));
  r.cancelable = !d.chain.empty() && d.chain.back().cancelable;
  if (!attach_select_check(d, r)) {
    push_group(L, {});
    return 1;
  }
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    push_group(T, std::vector<CardIdx>(res.picks.begin(), res.picks.end()));
    return 1;
  };
  return lua_yield(L, 0);
}

// Duel.SelectCards(sel, g, min, max) → 고른 카드(대상 아님). 모르는 카드는 그 플레이어에게 뒷면으로 보인다
int d_SelectCards(lua_State* L) {
  return request_cards(L, check_player(L, 1), HINT_SELECT, cards_arg(L, 2),
                       check_u32(L, 3), check_u32(L, 4));
}

// Duel.SelectDiscard(p, min, max, f, ...) → p가 자기 패에서 고른 카드. 버리기는 Duel.SendToTrash(g, REASON_DISCARD…)
int d_SelectDiscard(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  std::vector<CardIdx> cands;
  for (CardIdx c : d.state.zones.get(d.state.zones.find(p, ZoneKind::Hand)).cards)
    if (pass_filter(L, 4, c, 5, lua_gettop(L))) cands.push_back(c);
  return request_cards(L, p, HINT_DISCARD, cands, check_u32(L, 2), check_u32(L, 3));
}

// Duel.SelectOption(p, desc1, desc2, …) → 고른 번호(0부터). 확정 전이면 취소할 수 있다
// desc는 aux.Stringid 번호. 문자열을 넘기면(테스트용) 설명 없음
int select_option(lua_State* L, bool secret) {
  Duel& d = D(L);
  Request r;
  r.secret = secret;
  r.type = ReqType::SelectOption;
  r.player = check_player(L, 1);
  r.hint = HINT_MODE;
  // SelectOption(p, card, desc, ...): 「それぞれ」처럼 카드마다 물을 때 그 카드를 요청에 붙인다(화면이 보여 준다)
  // 카드 자리에 nil이 와도(카드를 못 찾았을 때) 선택지로 세지 않는다
  int first = 2;
  if (lua_isnil(L, 2) || luaL_testudata(L, 2, kCardMeta)) {
    if (!lua_isnil(L, 2)) r.source = check_card(L, 2);
    first = 3;
  }
  for (int i = first; i <= lua_gettop(L); ++i) {
    r.options.push_back(static_cast<uint32_t>(i - first));
    r.option_descs.push_back(lua_type(L, i) == LUA_TNUMBER ? static_cast<uint32_t>(lua_tointeger(L, i)) : 0);
  }
  if (r.options.empty()) {
    lua_pushinteger(L, 0);
    return 1;
  }
  r.cancelable = !d.chain.empty() && d.chain.back().cancelable;
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    lua_pushinteger(T, res.picks[0]);
    return 1;
  };
  return lua_yield(L, 0);
}

int d_SelectOption(lua_State* L) { return select_option(L, false); }
// Duel.SelectSecretOption(p, desc1, …) — 「対戦相手に見せずに」: SelectOption과 같지만 고른 것을 상대·관전자에게 알리지 않는다
int d_SelectSecretOption(lua_State* L) { return select_option(L, true); }

// Duel.SelectModes(p, min, max, desc, ...) → 고른 번호의 표(0부터, 작은 번호부터). 「以下の４つから２つまで選ぶ」
int d_SelectModes(lua_State* L) {
  Duel& d = D(L);
  Request r;
  r.type = ReqType::SelectOption;
  r.player = check_player(L, 1);
  r.hint = HINT_MODE;
  for (int i = 4; i <= lua_gettop(L); ++i) {
    r.options.push_back(static_cast<uint32_t>(i - 4));
    r.option_descs.push_back(lua_type(L, i) == LUA_TNUMBER ? static_cast<uint32_t>(lua_tointeger(L, i)) : 0);
  }
  if (r.options.empty()) return luaL_error(L, "SelectModes: 선택지가 없음");
  const auto n = static_cast<uint32_t>(r.options.size());
  r.max = std::min(n, static_cast<uint32_t>(check_count(L, 3)));
  r.min = std::min(r.max, static_cast<uint32_t>(check_count(L, 2)));
  r.cancelable = !d.chain.empty() && d.chain.back().cancelable;
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    std::vector<uint32_t> picks = res.picks;
    std::sort(picks.begin(), picks.end());
    lua_newtable(T);
    for (size_t i = 0; i < picks.size(); ++i) {
      lua_pushinteger(T, picks[i]);
      lua_rawseti(T, -2, static_cast<lua_Integer>(i + 1));
    }
    return 1;
  };
  return lua_yield(L, 0);
}

// Duel.ReplaceBanish(c) — 처리 중인 효과로 바니시되려는 c를 대체 효과(【チャーム】·EFFECT_BANISH_REPLACE)로 대신했는가(컨트롤러가 고른다)
int d_ReplaceBanish(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const EffectId re = reason_effect(d);
  d.lua_task = [&d, c, re]() { return d.replace_banish(c, REASON_EFFECT, re); };
  return lua_yield(L, 0);
}
// Duel.LoseAbility(e, reset) — 「（ターン終了時まで、）この能力を失う」: 능력 e를 reset까지 잃는다(그 카드가 장을 떠나면 새 객체)
int d_LoseAbility(lua_State* L) {
  Duel& d = D(L);
  const EffectId e = check_effect(L, 1).id;
  const uint32_t reset = lua_isnoneornil(L, 2) ? (RESET_PHASE | PHASE_END) : check_u32(L, 2);
  d.suppress_effect(e, reason_player(d), reset);
  return 0;
}
// Duel.ModifyCost(c, cost, p) → cost에 다른 효과의 수정(감소·増える)을 적용한 코스트(「基本コストは…になる」 뒤, WX03-005 FAQ 1)
int d_ModifyCost(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const PlayerId p = lua_isnoneornil(L, 3) ? reason_player(d) : check_player(L, 3);
  lua_pushstring(L, d.modified_cost(p, c, luaL_checkstring(L, 2)).c_str());
  return 1;
}
// Duel.IsAttackGuarded() — EVENT_ATTACK_END에서: 그 루리그 어택의 대미지를 모두 【ガード】했는가(WXK11-006)
int d_IsAttackGuarded(lua_State* L) { lua_pushboolean(L, D(L).attack_all_guarded); return 1; }
// Duel.IsAttackDamaged() — 지금 어택(EVENT_ATTACK_END까지)으로 상대에게 데미지를 줬는가. 【ランサー】 크러시는 데미지가 아니다
int d_IsAttackDamaged(lua_State* L) { lua_pushboolean(L, D(L).attack_damaged); return 1; }
// Duel.NegateCoinTechs(turn, reset) — 「このターンの前のターンに発動したコイン技を無効にする」(WX16-002): turn에 발동한 コイン技(EFFECT_FLAG_COIN_TECH)가 만든 효과를 멈춘다
int d_NegateCoinTechs(lua_State* L) {
  Duel& d = D(L);
  const uint32_t turn = check_u32(L, 1);
  const uint32_t reset = lua_isnoneornil(L, 2) ? (RESET_PHASE | PHASE_END) : check_u32(L, 2);
  d.suppress_coin_techs(turn, reason_player(d), reset);
  return 0;
}
// Duel.AttachFaceDown(c, host) — c를 host(장의 시그니)에 뒷면으로 붙인다(「それにあなたの手札からカード１枚を裏向きで付ける」 WX16-003).
// 【チャーム】과는 따로 붙는다(FAQ 6). 붙은 시그니가 떠나면 룰 처리로 트래시(EFFECT_ATTACH_RETURN이 없으면)
int d_AttachFaceDown(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1), host = check_card(L, 2);
  const bool ok = (d.location_of(host) & LOCATION_SZONE) != 0;
  if (ok) d.state.attach(c, host, false, true);
  lua_pushboolean(L, ok);
  return 1;
}
// Duel.Charm(c, host) — c를 host의 【チャーム】으로. 이미 붙어 있거나 장을 떠났으면 false
int d_Charm(lua_State* L) { lua_pushboolean(L, D(L).attach_charm(check_card(L, 1), check_card(L, 2))); return 1; }
// c:GetCharm() — 붙어 있는 【チャーム】(없으면 nil)
int c_GetCharm(lua_State* L) { push_card(L, D(L).state.charm_of(check_card(L, 1))); return 1; }
// Duel.SetLrigType(c, LRIG_X) — 이 루리그는 그 루리그 타입을 가진다(게임을 시작할 때 고르는 것)
int d_SetLrigType(lua_State* L) {
  D(L).state.cards.get(check_card(L, 1)).chosen_lrig_types = {check_u32(L, 2)};
  return 0;
}
// Duel.GetPhase() → 지금 페이즈(PHASE_*)
int d_GetPhase(lua_State* L) { lua_pushinteger(L, D(L).phase); return 1; }
// Duel.GetStep() — 어택 페이즈의 스텝(STEP_SIGNI_ATTACK·STEP_LRIG_ATTACK, 그 밖은 0. 「シグニアタックステップの間」 WX25-P2-004)
int d_GetStep(lua_State* L) { lua_pushinteger(L, D(L).step); return 1; }
// Duel.ShuffleLife(p) — 「(ライフクロスの)残りをシャッフルする」(WX25-P2-026)
int d_ShuffleLife(lua_State* L) {
  Duel& d = D(L);
  d.state.shuffle(d.state.zones.find(check_player(L, 1), ZoneKind::LifeCloth));
  return 0;
}

// Duel.PutOnField(c, p, no_play, down, no_rise, zone) → 장에 냈는가. 놓을 시그니 존은 p가 고른다(레벨·리미트를 넘으면 못 낸다. 용어집: リミット)
int d_PutOnField(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const PlayerId p = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  const bool no_play = lua_toboolean(L, 3);  // 「それの【出】能力は発動しない」
  const bool down = lua_toboolean(L, 4);     // 「ダウン状態で場に出す」
  const bool no_rise = lua_toboolean(L, 5);  // 「【ライズ】を無視して」: 빈 존에만, 겹치지 않는다(WXK08-003 FAQ 1)
  if (no_rise) d.ignore_rise_ = c;
  auto zones = d.signi_zones_for(c, p);
  if (no_rise) d.ignore_rise_ = kNoCard;
  // 6번째 인자가 존 이름이면 그 존에만(「中央のシグニゾーンに出す」 WXDi-P03-087)
  if (lua_type(L, 6) == LUA_TSTRING) {
    const std::string want = lua_tostring(L, 6);
    std::erase_if(zones, [&](ZoneId z) { return d.state.zones.get(z).name != want; });
  }
  // 「自身の効果によって手札以外からシグニを場に出せない」(WX22-024).
  // value 1: 「自分のシグニの効果によってシグニを新たに場に出せない」(WXK11-042): 손에서도, 그 플레이어의 시그니가 낸 것만
  if (d.effects.seen(EFFECT_NO_PUT_NONHAND)) {
    const Effect* re = d.effects.get(reason_effect(d));
    for (Effect* e : d.player_effects(p, EFFECT_NO_PUT_NONHAND)) {
      if (e->value == 1 || e->value == 2) {
        // value 2: 「自分の、シグニとスペルの効果によって」(WX25-P3-009)
        const CardIdx src = !re ? kNoCard : (re->type & kActionTypes) || re->printed ? re->handler : re->owner_card;
        const uint32_t kinds = e->value == 2 ? (TYPE_SIGNI | TYPE_SPELL) : TYPE_SIGNI;
        if (re && re->owner_player == p && src != kNoCard && (d.type_of(src) & kinds)) zones.clear();
      } else if (!(d.location_of(c) & LOCATION_HAND) && (!re || re->owner_player == p)) {
        zones.clear();
      }
    }
  }
  if (zones.empty()) {
    lua_pushboolean(L, false);
    return 1;
  }
  // 존을 고르고, 2체 이상 라이즈면 나머지 소재를 고른 뒤 옮긴다(효과로 낼 때도 라이즈 조건을 채운다. 용어집: ライズ)
  const EffectId re = reason_effect(d);
  d.lua_task = [&d, c, p, no_play, down, zones, re, no_rise]() -> Task<bool> {
    if (no_rise) d.ignore_rise_ = c;
    const bool ok = co_await d.put_on_field(c, p, zones, no_play, down, re);
    d.ignore_rise_ = kNoCard;
    co_return ok;
  };
  return lua_yield(L, 0);
}

// Duel.PutOnFieldAttacking(c, p) → 「アタックしているシグニとしてダウン状態で場に出す」. 빈 시그니 존 어디든(WDK-F03-15 FAQ 4).
// 【出】을 처리한 뒤 정면과 배틀하거나 데미지를 준다. 「アタックしたとき」는 트리거하지 않는다(WDK-F03-15 FAQ 2)
int d_PutOnFieldAttacking(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const PlayerId p = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  const auto zones = d.signi_zones_for(c, p);
  if (zones.empty()) {
    lua_pushboolean(L, false);
    return 1;
  }
  Request r;
  r.type = ReqType::SelectOption;
  r.player = p;
  r.hint = HINT_ZONE;
  r.options.assign(zones.begin(), zones.end());
  d.lua_request = std::move(r);
  d.lua_reply = [&d, c, p](lua_State* T, const Response& res) {
    d.move_card(c, static_cast<ZoneId>(res.picks[0]), REASON_EFFECT, p, Pos::Top, reason_effect(d));
    d.set_flags(c, d.state.cards.get(c).flags | CF_DOWN);
    d.add_extra_attacker(c);
    lua_pushboolean(T, true);
    return 1;
  };
  return lua_yield(L, 0);
}

// 필터 f(c, ...)를 부른다. f가 nil이면 통과
bool pass_filter(lua_State* L, int fidx, CardIdx c, int extra_from, int extra_to) {
  if (lua_isnoneornil(L, fidx)) return true;
  lua_pushvalue(L, fidx);
  push_card(L, c);
  for (int i = extra_from; i <= extra_to; ++i) lua_pushvalue(L, i);
  if (lua_pcall(L, 1 + std::max(0, extra_to - extra_from + 1), 1, 0) != LUA_OK) {
    D(L).log(std::string("필터 오류: ") + lua_tostring(L, -1));
    lua_pop(L, 1);
    return false;
  }
  const bool ok = lua_toboolean(L, -1);
  lua_pop(L, 1);
  return ok;
}

// (f, player, s, o, ex, ...) 형태 인자로 후보를 모은다. first = f의 스택 위치
std::vector<CardIdx> gather(lua_State* L, int first, int ex_idx, int extra_from) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, first + 1);
  const uint32_t self_loc = static_cast<uint32_t>(luaL_checkinteger(L, first + 2));
  const uint32_t opp_loc = static_cast<uint32_t>(luaL_checkinteger(L, first + 3));
  const CardIdx ex = lua_isuserdata(L, ex_idx) ? check_card(L, ex_idx) : kNoCard;
  std::vector<CardIdx> out;
  for (CardIdx c : d.cards_in(p, self_loc, opp_loc)) {
    if (c == ex) continue;
    if (pass_filter(L, first, c, extra_from, lua_gettop(L))) out.push_back(c);
  }
  return out;
}

void push_group(lua_State* L, const std::vector<CardIdx>& cards);

// Duel.IsExistingTarget(f, player, s, o, count, ex, ...)
int d_IsExistingTarget(lua_State* L) {
  const auto n = static_cast<size_t>(luaL_checkinteger(L, 5));
  lua_pushboolean(L, gather(L, 1, 6, 7).size() >= n);
  return 1;
}

// Duel.GetMatchingGroup(f, player, s, o, ex, ...)
int d_GetMatchingGroup(lua_State* L) {
  push_group(L, gather(L, 1, 5, 6));
  return 1;
}

// Duel.SelectTarget(sel_player, f, player, s, o, min, max, ex, ...)
// 고른 카드는 지금 처리 중인 사용·발동의 대상으로 기록된다. 확정 전이면 취소할 수 있다
int select_target(lua_State* L, PlayerId sel, std::vector<CardIdx> cands, uint32_t mn, uint32_t mx) {
  Duel& d = D(L);
  // 【シャドウ】: 상대가 대상으로 할 수 없다(장의 카드). 【シャドウ（…）】는 그 종류의 효과만
  std::erase_if(cands, [&](CardIdx c) { return d.shadowed(c, sel); });
  // 「N枚まで」가 아니면 N장을 다 대상으로 할 수 없을 때 1장도 대상으로 할 수 없다(WD22-021 FAQ 1·5, WD20-006 FAQ 3)
  if (cands.empty() || cands.size() < mn || d.chain.empty()) {
    drop_select_check(d);
    push_group(L, {});
    return 1;
  }
  Request r;
  r.type = ReqType::SelectCards;
  r.player = sel;
  r.hint = HINT_TARGET;
  r.options.assign(cands.begin(), cands.end());
  r.min = mn;
  r.max = std::max(mn, mx);
  r.cancelable = d.chain.back().cancelable;
  if (!attach_select_check(d, r)) {
    push_group(L, {});
    return 1;
  }
  // 「可能ならばこのシグニを対象とする」(EFFECT_MUST_TARGET): 상대가 고를 때 그 시그니 중 하나는 넣는다. 값이 없으면 시그니의 능력·효과만
  // (「シグニの能力かシグニの効果で」 WXDi-P03-053), 값 1이면 모든 능력·효과(「能力か効果で」 WX25-CP1-060 FAQ 1).
  // 「…まで」면 고르지 않아도 된다(WXDi-P03-053 FAQ 1)
  if (d.effects.seen(EFFECT_MUST_TARGET)) {
    // 플레이어에 등록된 효과(지연 효과 등)는 처리 중 카드가 없다: 그 효과를 만든 카드로 본다
    CardIdx src = d.chain.back().card;
    if (src == kNoCard)
      if (const Effect* e = d.effects.get(d.chain.back().effect)) src = e->owner_card;
    const bool by_signi = src != kNoCard && (d.type_of(src) & TYPE_SIGNI);
    std::vector<CardIdx> must;
    for (CardIdx c : cands)
      if (d.state.cards.get(c).controller != sel && (by_signi ? d.has_keyword(c, EFFECT_MUST_TARGET) : d.must_target_any(c))) must.push_back(c);
    if (!must.empty()) {
      auto inner = std::move(r.check);
      r.check = [must, inner](const std::vector<uint32_t>& picks, Retry& why) {
        if (!picks.empty() && std::none_of(picks.begin(), picks.end(), [&](uint32_t p) {
              return std::find(must.begin(), must.end(), static_cast<CardIdx>(p)) != must.end();
            })) {
          why = {WX_RETRY_MUST_TARGET};
          return false;
        }
        return !inner || inner(picks, why);
      };
    }
  }
  d.lua_request = std::move(r);
  d.lua_reply = [&d](lua_State* T, const Response& res) {
    std::vector<CardIdx> picked(res.picks.begin(), res.picks.end());
    for (CardIdx c : picked) d.chain.back().targets.push_back({c, d.state.cards.get(c).oid});
    if (!picked.empty()) {
      Event ev;
      ev.code = EVENT_TARGETED;
      ev.cards = picked;
      ev.reason_player = d.chain.back().player;
      ev.reason_effect = d.chain.back().effect;
      d.raise(ev);
    }
    push_group(T, picked);
    return 1;
  };
  return lua_yield(L, 0);
}

int d_SelectTarget(lua_State* L) {
  return select_target(L, check_player(L, 1), gather(L, 2, 8, 9), static_cast<uint32_t>(luaL_checkinteger(L, 6)),
                       static_cast<uint32_t>(luaL_checkinteger(L, 7)));
}

// Duel.SelectTargetGroup(sel_player, g, min, max) — 그룹(아래 카드 등 위치로 모을 수 없는 카드)에서 대상을 고른다
int d_SelectTargetGroup(lua_State* L) {
  return select_target(L, check_player(L, 1), cards_arg(L, 2), check_u32(L, 3), check_u32(L, 4));
}

const ActCtx* ctx_of(Duel& d, EffectId e) {
  for (auto it = d.chain.rbegin(); it != d.chain.rend(); ++it)
    if (e == kNoEffect || it->effect == e) return &*it;
  return nullptr;
}

int d_GetFirstTarget(lua_State* L) {
  const ActCtx* ctx = ctx_of(D(L), kNoEffect);
  push_card(L, ctx && !ctx->targets.empty() ? ctx->targets.front().first : kNoCard);
  return 1;
}

int d_GetTargets(lua_State* L) {
  std::vector<CardIdx> out;
  if (const ActCtx* ctx = ctx_of(D(L), kNoEffect))
    for (auto [c, oid] : ctx->targets) out.push_back(c);
  push_group(L, out);
  return 1;
}

// 대상으로 고른 객체가 아직 같은 객체인가(장을 떠났다 오면 새 객체라 false)
int c_IsRelateToEffect(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const Effect& e = check_effect(L, 2);
  bool ok = false;
  if (const ActCtx* ctx = ctx_of(d, e.id))
    for (auto [t, oid] : ctx->targets) ok |= t == c && d.state.cards.get(c).oid == oid;
  lua_pushboolean(L, ok);
  return 1;
}

// Duel.Banish(c 또는 g) → 바니시한 장수. 시그니 존에 있는 것만(「すべてのシグニをバニッシュする」 WD02-007)
// 겹친 대체(EFFECT_MOVE_REDIRECT)를 고른 뒤 이어서 바니시한다. 1번 인자의 카드·묶음은 스택에 그대로 있다
int banish_rest(lua_State* L, int, lua_KContext) {
  Duel& d = D(L);
  const PlayerId rp = d.chain.empty() ? d.turn_player : d.chain.back().player;
  int n = 0;
  // 동시에 바니시하므로 「バニッシュされない」는 처음에 판정한다(WD20-011 FAQ 3)
  std::vector<CardIdx> list = cards_arg(L, 1);
  std::erase_if(list, [&](CardIdx c) { return d.banish_blocked(c, REASON_EFFECT, rp); });
  for (CardIdx c : list)
    if ((d.location_of(c) & LOCATION_SZONE) && d.banish(c, REASON_EFFECT, rp, reason_effect(d))) ++n;
  lua_pushinteger(L, n);
  return 1;
}
int d_Banish(lua_State* L) {
  Duel& d = D(L);
  if (!lua_isyieldable(L) || !d.effects.seen(EFFECT_MOVE_REDIRECT)) return banish_rest(L, 0, 0);
  const PlayerId rp = d.chain.empty() ? d.turn_player : d.chain.back().player;
  const EffectId re = reason_effect(d);
  const Effect* src = d.effects.get(re);
  const CardIdx killer = src ? src->handler : kNoCard;
  std::vector<CardIdx> list = cards_arg(L, 1);
  std::erase_if(list, [&](CardIdx c) { return !(d.location_of(c) & LOCATION_SZONE); });
  d.lua_task = [&d, list, rp, killer]() -> Task<bool> {
    for (CardIdx c : list) co_await d.choose_redirect(c, LOCATION_ENA, REASON_EFFECT | REASON_BANISH, rp, killer);
    co_return true;
  };
  return lua_yieldk(L, 0, 0, banish_rest);
}

// Duel.GetCrushLog(p) — 이 턴에 크러시된 p의 라이프 클로스마다 크러시한 카드의 그때 정보
// {card, controller, type, color, classes = {code, ...}, all_class}(크러시한 카드가 없던 것은 없다)
int d_GetCrushLog(lua_State* L) {
  const auto& log = D(L).players[check_player(L, 1)].crush_log;
  lua_createtable(L, static_cast<int>(log.size()), 0);
  for (size_t i = 0; i < log.size(); ++i) {
    const CrushRecord& r = log[i];
    lua_createtable(L, 0, 6);
    push_card(L, r.src);
    lua_setfield(L, -2, "card");
    lua_pushinteger(L, r.controller);
    lua_setfield(L, -2, "controller");
    lua_pushinteger(L, r.type);
    lua_setfield(L, -2, "type");
    lua_pushinteger(L, r.color);
    lua_setfield(L, -2, "color");
    push_ids(L, r.classes);
    lua_setfield(L, -2, "classes");
    lua_pushboolean(L, r.all_class);
    lua_setfield(L, -2, "all_class");
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  return 1;
}
// Duel.GetCrushedCount(p, prev) — 이 턴(prev면 직전 턴)에 크러시된 p의 라이프 클로스 수
int d_GetCrushedCount(lua_State* L) {
  const auto& pl = D(L).players[check_player(L, 1)];
  lua_pushinteger(L, lua_toboolean(L, 2) ? pl.crushed_last_turn : pl.crushed_this_turn);
  return 1;
}
// c:IsLevelBetween(lo, hi) — 레벨이 lo~hi인가(덱·패·트래시의 카드를 볼 때. EFFECT_ANY_LEVEL의 레벨도)
int c_IsLevelBetween(lua_State* L) {
  Duel& d = D(L);
  const uint32_t mask = d.any_levels(check_card(L, 1));
  const lua_Integer lo = luaL_checkinteger(L, 2), hi = luaL_checkinteger(L, 3);
  bool ok = false;
  for (lua_Integer v = std::max<lua_Integer>(lo, 0); v <= hi && v < 32; ++v) ok |= (mask >> v) & 1;
  lua_pushboolean(L, ok);
  return 1;
}
// c:CanBeLevel(lv) — 효과가 참조할 때 레벨 lv로 다룰 수 있는가 / c:GetAnyLevels() — 그 레벨 비트
int c_CanBeLevel(lua_State* L) {
  const lua_Integer lv = luaL_checkinteger(L, 2);
  lua_pushboolean(L, lv >= 0 && lv < 32 && ((D(L).any_levels(check_card(L, 1)) >> lv) & 1));
  return 1;
}
int c_GetAnyLevels(lua_State* L) {
  lua_pushinteger(L, D(L).any_levels(check_card(L, 1)));
  return 1;
}
// Duel.Exclude(c 또는 g) — ゲームから除外する
int d_Exclude(lua_State* L) { return move_to(L, ZoneKind::Exclude); }
// 「…を【ビート】にする」: 주인의 【ビート】로(용어집: ビート)
int d_Beat(lua_State* L) { return move_to(L, ZoneKind::Beat); }
// Duel.PutLrigFaceDown(c 또는 g) — 「ルリグゾーンに裏向きで置く」: 주인의 루리그 존에 뒷면으로(주인만 본다, WXDi-P09-066)
int d_PutLrigFaceDown(lua_State* L) { return move_to(L, ZoneKind::LrigFaceDown); }
// c:GetUnderGroup() — 이 카드의 밑에 있는 카드
int c_GetUnderGroup(lua_State* L) {
  const std::vector<CardIdx> under = D(L).state.cards.get(check_card(L, 1)).under;
  push_group(L, under);
  return 1;
}
// Duel.SetTrap(c, p, zone) — c를 p의 시그니 존 하나에 【トラップ】으로 설치한다(존은 p가 고른다. zone을 주면 그 존에:
// 「それがあったシグニゾーンに」·「そのシグニゾーンに」). 이미 있던 것은 트래시로
int d_SetTrap(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  if (!lua_isnoneornil(L, 3)) {
    const ZoneId z = static_cast<ZoneId>(luaL_checkinteger(L, 3));
    const bool ok = z < d.state.zones.size() && d.state.zones.get(z).kind == ZoneKind::Signi && !d.state.zones.get(z).absent &&
                    d.state.cards.get(c).zone != kNoZone;
    if (ok) d.set_trap(c, z);
    lua_pushboolean(L, ok);
    return 1;
  }
  Request r;
  r.type = ReqType::SelectOption;
  r.player = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  r.hint = HINT_ZONE;
  for (ZoneId z : d.state.zones.zones_of(r.player, ZoneKind::Signi))
    if (!d.state.zones.get(z).absent && d.state.zones.get(z).layer(kLayerTrap) != c) r.options.push_back(z);
  if (r.options.empty() || d.state.cards.get(c).zone == kNoZone) {
    lua_pushboolean(L, false);
    return 1;
  }
  d.lua_request = std::move(r);
  d.lua_reply = [&d, c](lua_State* T, const Response& res) {
    d.set_trap(c, static_cast<ZoneId>(res.picks[0]));
    lua_pushboolean(T, true);
    return 1;
  };
  return lua_yield(L, 0);
}
// Duel.SetSeed(c, p, zone) — c를 p의 시그니 존 하나에 【シード】로 낸다(존은 p가 고른다. 시그니가 있는 존도. zone을 주면 그 존에). 이미 있던 것은 트래시로
int d_SetSeed(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  if (!lua_isnoneornil(L, 3)) {
    const ZoneId z = static_cast<ZoneId>(luaL_checkinteger(L, 3));
    const bool ok = z < d.state.zones.size() && d.state.zones.get(z).kind == ZoneKind::Signi && !d.state.zones.get(z).absent &&
                    d.state.cards.get(c).zone != kNoZone;
    if (ok) d.set_seed(c, z);
    lua_pushboolean(L, ok);
    return 1;
  }
  Request r;
  r.type = ReqType::SelectOption;
  r.player = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  r.hint = HINT_ZONE;
  for (ZoneId z : d.state.zones.zones_of(r.player, ZoneKind::Signi))
    if (!d.state.zones.get(z).absent && d.state.zones.get(z).layer(kLayerSeed) != c) r.options.push_back(z);
  if (r.options.empty() || d.state.cards.get(c).zone == kNoZone) {
    lua_pushboolean(L, false);
    return 1;
  }
  d.lua_request = std::move(r);
  d.lua_reply = [&d, c](lua_State* T, const Response& res) {
    d.set_seed(c, static_cast<ZoneId>(res.picks[0]));
    lua_pushboolean(T, true);
    return 1;
  };
  return lua_yield(L, 0);
}
// Duel.SetMagicBox(c, p, zone) — c를 p의 시그니 존 하나에 【マジックボックス】로 설치한다(존은 p가 고른다. 시그니가 있는 존도.
// zone을 주면 그 존에). 있던 것은 앞면으로 트래시에(용어집)
int d_SetMagicBox(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  if (!lua_isnoneornil(L, 3)) {
    const ZoneId z = static_cast<ZoneId>(luaL_checkinteger(L, 3));
    const bool ok = z < d.state.zones.size() && d.state.zones.get(z).kind == ZoneKind::Signi && !d.state.zones.get(z).absent &&
                    d.state.cards.get(c).zone != kNoZone;
    if (ok) d.set_magicbox(c, z);
    lua_pushboolean(L, ok);
    return 1;
  }
  Request r;
  r.type = ReqType::SelectOption;
  r.player = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  r.hint = HINT_ZONE;
  for (ZoneId z : d.state.zones.zones_of(r.player, ZoneKind::Signi))
    if (!d.state.zones.get(z).absent && d.state.zones.get(z).layer(kLayerBox) != c) r.options.push_back(z);
  if (r.options.empty() || d.state.cards.get(c).zone == kNoZone) {
    lua_pushboolean(L, false);
    return 1;
  }
  d.lua_request = std::move(r);
  d.lua_reply = [&d, c](lua_State* T, const Response& res) {
    d.set_magicbox(c, static_cast<ZoneId>(res.picks[0]));
    lua_pushboolean(T, true);
    return 1;
  };
  return lua_yield(L, 0);
}
// Duel.GetMagicBox(zone) → 그 존의 【マジックボックス】(없으면 nil) · Duel.OpenMagicBox(c) → 시그니로 했으면 true · Duel.TrashMagicBox(c) → 앞면으로 트래시에
int d_GetMagicBox(lua_State* L) {
  Duel& d = D(L);
  const ZoneId z = static_cast<ZoneId>(luaL_checkinteger(L, 1));
  const CardIdx c = z < d.state.zones.size() ? d.state.zones.get(z).layer(kLayerBox) : kNoCard;
  if (c == kNoCard) lua_pushnil(L);
  else push_card(L, c);
  return 1;
}
int d_OpenMagicBox(lua_State* L) { lua_pushboolean(L, D(L).open_magicbox(check_card(L, 1))); return 1; }
int d_TrashMagicBox(lua_State* L) {
  Duel& d = D(L);
  lua_pushboolean(L, d.trash_magicbox(check_card(L, 1), reason_player(d)));
  return 1;
}
// ── 시그니 존 뒷면 층(3번 이후: LAYER_FACEDOWN = 효과로 뒷면이 된 카드, 100부터 오리카 층. 규칙은 스크립트) ──
// Duel.SetLayer(c, layer, p, zone) → 놓았으면 true. zone이 없으면 p가 자기 시그니 존을 고른다(같은 층의 원래 카드는 앞면으로 트래시)
int d_SetLayer(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const uint32_t layer = check_u32(L, 2);
  luaL_argcheck(L, layer > kLayerBox, 2, "0~2번 층은 SetTrap·SetSeed·SetMagicBox로");
  if (!lua_isnoneornil(L, 4)) {
    const ZoneId z = static_cast<ZoneId>(luaL_checkinteger(L, 4));
    lua_pushboolean(L, z < d.state.zones.size() && d.state.cards.get(c).zone != kNoZone && d.set_layer(c, z, layer));
    return 1;
  }
  Request r;
  r.type = ReqType::SelectOption;
  r.player = lua_isnoneornil(L, 3) ? reason_player(d) : check_player(L, 3);
  r.hint = HINT_ZONE;
  for (ZoneId z : d.state.zones.zones_of(r.player, ZoneKind::Signi))
    if (!d.state.zones.get(z).absent && d.state.zones.get(z).layer(layer) != c) r.options.push_back(z);
  if (r.options.empty() || d.state.cards.get(c).zone == kNoZone) {
    lua_pushboolean(L, false);
    return 1;
  }
  d.lua_request = std::move(r);
  d.lua_reply = [&d, c, layer](lua_State* T, const Response& res) {
    lua_pushboolean(T, d.set_layer(c, static_cast<ZoneId>(res.picks[0]), layer));
    return 1;
  };
  return lua_yield(L, 0);
}
// Duel.GetLayerCard(zone, layer) → 그 존 그 층의 카드(없으면 nil) · Duel.OpenLayer(c) → 그 자리에서 앞면으로 했으면 true · c:GetLayer() → 층 번호(아니면 nil)
int d_GetLayerCard(lua_State* L) {
  Duel& d = D(L);
  const ZoneId z = static_cast<ZoneId>(luaL_checkinteger(L, 1));
  const CardIdx c = z < d.state.zones.size() ? d.state.zones.get(z).layer(check_u32(L, 2)) : kNoCard;
  if (c == kNoCard) lua_pushnil(L);
  else push_card(L, c);
  return 1;
}
int d_OpenLayer(lua_State* L) { lua_pushboolean(L, D(L).open_layer(check_card(L, 1))); return 1; }
int c_GetLayer(lua_State* L) {
  const uint32_t l = D(L).state.layer_of(check_card(L, 1));
  if (l == State::kNoLayer) lua_pushnil(L);
  else lua_pushinteger(L, l);
  return 1;
}
// Duel.Bloom(c) — 【シード】를 개화한다. 같은 존에 시그니가 있으면 그대로이고 false
int d_Bloom(lua_State* L) { lua_pushboolean(L, D(L).bloom(check_card(L, 1))); return 1; }
// Duel.Reface(c) — 「このシグニを裏向きにし、表向きにする」: 그 자리에서 새 객체가 된다(【出】 없음). 됐으면 true
int d_Reface(lua_State* L) { lua_pushboolean(L, D(L).reface(check_card(L, 1))); return 1; }
// Duel.CenterGrewThisTurn(p) — 이 턴에 p의 센터 루리그가 그로우했는가(그로우 페이즈·효과 모두)
int d_CenterGrewThisTurn(lua_State* L) {
  Duel& d = D(L);
  lua_pushboolean(L, d.center_grew_turn_[check_player(L, 1)] == d.turn_count + 1);
  return 1;
}
// Duel.GrowByEffect(c, p) — 효과로 센터 루리그를 c로 그로우한다(코스트 없이, 같은 레벨도). 못 하면 false
int d_GrowByEffect(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  d.no_play_trigger = lua_toboolean(L, 3);  // 「この方法でグロウしたルリグの【出】能力は発動しない」
  // 네 번째 값: 통상 그로우 조건을 지킨다(체크 존의 뒤집은 카드로도. 「…にグロウコストを支払わずにグロウする」)
  lua_pushboolean(L, d.grow_by_effect(p, check_card(L, 1), lua_toboolean(L, 4)));
  d.no_play_trigger = false;
  return 1;
}
// Duel.UseFree(c, p) — c를 p가 코스트를 내지 않고 사용한다(아츠·스펠. 상대 패·덱의 스펠도. 한정 조건은 보지 않는다). 쓰면 true
int d_UseFree(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const PlayerId p = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  const EffectId eid = d.activate_effect(c);
  if (eid == kNoEffect) {
    lua_pushboolean(L, false);
    return 1;
  }
  const bool pay = lua_toboolean(L, 3);  // 「そのコストを支払って使用する」(WX12-003)
  // 4번째: 왼쪽 위 코스트의 배수(「コストを２倍支払って使用する」, WXK06-005). 있으면 코스트를 낸다
  const uint32_t mult = lua_isnoneornil(L, 4) ? 1 : check_u32(L, 4);
  d.lua_task = [&d, c, p, eid, pay, mult]() -> Task<bool> {
    d.free_use_ = !pay && mult == 1;
    d.cost_mult_ = mult;
    const bool ok = co_await d.use_card(Action{ActionKind::UseCard, c, kNoZone, eid, p});
    d.free_use_ = false;
    d.cost_mult_ = 1;
    co_return ok;
  };
  return lua_yield(L, 0);
}
// Duel.GetFieldTrashedCount(p) → 이 페이즈에 장에서 트래시에 놓인 p의 시그니 수(「このアタックフェイズの間に…場からトラッシュに置かれていた」)
int d_GetFieldTrashedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].field_trashed_phase);
  return 1;
}
// Duel.GetLeftFieldThisPhase(p) → 이 페이즈에 장을 떠난 p의 시그니(지금 어디 있든)
int d_GetLeftFieldThisPhase(lua_State* L) {
  std::vector<CardIdx> list = D(L).players[check_player(L, 1)].left_field_phase;
  std::sort(list.begin(), list.end());
  list.erase(std::unique(list.begin(), list.end()), list.end());
  push_group(L, list);
  return 1;
}
// Duel.GetEnaPlacedThisTurn(p, by_cost_effect, from) → 이 턴에 p의 에나 존에 놓인 카드(지금 어디 있든). 둘째가 true면 코스트·효과로 놓인 것만,
// from(LOCATION_*)이 있으면 그 위치에서 놓인 것만(놓일 때 기록해서 그 뒤 에나를 떠나도 맞다. 「デッキから…エナゾーンに移動していた」)
int d_GetEnaPlacedThisTurn(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const uint32_t from = lua_isnoneornil(L, 3) ? 0 : check_u32(L, 3);
  std::vector<CardIdx> list;
  for (auto [c, loc] : lua_toboolean(L, 2) ? d.ena_log_ce_[p] : d.ena_log_[p])
    if (!from || (loc & from)) list.push_back(c);
  std::sort(list.begin(), list.end());
  list.erase(std::unique(list.begin(), list.end()), list.end());
  push_group(L, list);
  return 1;
}
// Duel.UseExceedFree(p, lrig, n) → 「エクシードの値がｎ以下の能力１つをコストを支払わずに使用する」(lrig가 nil이면 내 루리그 모두)
int d_UseExceedFree(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const CardIdx lrig = lua_isnoneornil(L, 2) ? kNoCard : check_card(L, 2);
  const uint32_t n = check_u32(L, 3);
  d.lua_task = [&d, p, lrig, n]() { return d.use_exceed_free(p, lrig, n); };
  return lua_yield(L, 0);
}
// Duel.SwapSigni(a, b) — 같은 주인의 두 시그니의 자리를 바꾼다(같은 객체). b 자리가 비었으면 그 존 번호를 준다
int d_SwapSigni(lua_State* L) {
  Duel& d = D(L);
  const CardIdx a = check_card(L, 1);
  const ZoneId za = d.state.cards.get(a).zone;
  ZoneId zb;
  CardIdx b = kNoCard;
  if (lua_isinteger(L, 2) && !lua_isuserdata(L, 2)) zb = check_zone(L, 2);
  else {
    b = check_card(L, 2);
    zb = d.state.cards.get(b).zone;
  }
  const bool ok = (d.location_of(a) & LOCATION_SIGNI) && za != zb && d.state.zones.get(zb).kind == ZoneKind::Signi &&
                  d.state.zones.get(zb).owner == d.state.zones.get(za).owner && !d.state.zones.get(zb).absent &&
                  (b == kNoCard ? d.occupant(zb) == kNoCard : d.occupant(zb) == b);
  // 「…シグニゾーンに…新たに配置できない」면 바꾸지 못한다(WXDi-P14-068 FAQ 2)
  auto locked = [&] {
    const PlayerId zp = d.state.zones.get(za).owner;
    return d.zone_locked(a, zb, zp) || (b != kNoCard && d.zone_locked(b, za, zp));
  };
  if (!ok || locked()) {
    lua_pushboolean(L, false);
    return 1;
  }
  // 빈 자리를 거쳐 옮긴다: a → (b 자리), b → (a 자리). 장 안 이동이라 같은 객체
  // 바꾼 두 장은 한 이벤트(「同時に移動する効果の場合、1体以上が1回移動」 WXDi-P01-041 FAQ 2)
  auto moved = [&](std::vector<CardIdx> xs) {
    Event ev;
    ev.code = EVENT_SIGNI_MOVED;
    ev.cards = xs;
    ev.player = d.state.cards.get(xs[0]).controller;
    ev.reason = REASON_EFFECT;
    ev.reason_player = reason_player(d);
    ev.reason_effect = reason_effect(d);
    d.raise(ev);
  };
  if (b == kNoCard) {
    const bool ok2 = d.move_card(a, zb, REASON_EFFECT, reason_player(d), Pos::Top, reason_effect(d));
    if (ok2) moved({a});
    lua_pushboolean(L, ok2);
    return 1;
  }
  d.state.swap_field(a, b);
  moved({a, b});
  lua_pushboolean(L, true);
  return 1;
}
// Duel.IsPlayerAffected(p, code) — 플레이어에 그 효과가 걸려 있는가
int d_IsPlayerAffected(lua_State* L) {
  lua_pushboolean(L, D(L).player_affected(check_player(L, 1), check_u32(L, 2)));
  return 1;
}
// Duel.GetPaidEna() — 지금 사용 중인 카드의 코스트로 낸 에나(WX04-063)
int d_GetPaidEna(lua_State* L) {
  Duel& d = D(L);
  push_group(L, d.chain.empty() ? std::vector<CardIdx>{} : d.chain.back().paid);
  return 1;
}
// Duel.Grow(c, p, no_play) — 「センタールリグはグロウする（グロウコストは支払う）」(WXK02-029): 센터를 c로, 코스트를 내고.
// no_play면 「この方法でグロウしたルリグの【出】能力は発動しない」
int d_Grow(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const PlayerId p = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  const bool no_play = lua_toboolean(L, 3);
  d.lua_task = [&d, p, c, no_play]() -> Task<bool> {
    d.no_play_trigger = no_play;
    const bool ok = co_await d.grow_paying(p, c);
    d.no_play_trigger = false;
    co_return ok;
  };
  return lua_yield(L, 0);
}
// Duel.CanGrow(c, p) — 센터 루리그를 루리그 덱의 c로 통상대로 그로우할 수 있는가(레벨·루리그 타입·코스트, WXK02-029)
int d_CanGrow(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const PlayerId p = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  lua_pushboolean(L, d.can_grow(d.state.zones.find(p, ZoneKind::LrigCenter), c));
  return 1;
}
// Duel.CanGrowAssistToMain(assist, next, p) — 어시스트 루리그 assist를 루리그 덱의 일반 루리그 next로 그로우할 수 있는가(WX26-P1-049)
int d_CanGrowAssistToMain(lua_State* L) {
  Duel& d = D(L);
  const CardIdx a = check_card(L, 1), next = check_card(L, 2);
  const PlayerId p = lua_isnoneornil(L, 3) ? reason_player(d) : check_player(L, 3);
  lua_pushboolean(L, d.can_grow_assist_to_main(p, a, next));
  return 1;
}
// Duel.GrowAssistToMain(assist, next, p) — 어시스트 루리그 assist를 일반 루리그 next로 그로우한다(코스트 지불, WX26-P1-049)
int d_GrowAssistToMain(lua_State* L) {
  Duel& d = D(L);
  const CardIdx a = check_card(L, 1), next = check_card(L, 2);
  const PlayerId p = lua_isnoneornil(L, 3) ? reason_player(d) : check_player(L, 3);
  d.lua_task = [&d, p, a, next]() -> Task<bool> { co_return co_await d.grow_assist_to_main(p, a, next); };
  return lua_yield(L, 0);
}
// Duel.GetOppEffectLifeLeftCount(p) — 이 턴에 상대 효과로 다른 영역으로 이동한 p의 라이프 클로스 장수(대미지 크러시 제외, WX26-P1-048)
int d_GetOppEffectLifeLeftCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].opp_effect_life_left_this_turn);
  return 1;
}
// Duel.Damage(p) — 「対戦相手にダメージを与える」(라이프 1장 크러시, 없으면 승리)
int d_Damage(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1), by = reason_player(d);
  const Effect* re = d.effects.get(reason_effect(d));
  const CardIdx src = re ? re->handler : kNoCard;  // 데미지를 주는 효과의 카드(「ルリグによって」)
  d.lua_task = [&d, p, by, src]() { return d.damage_by_effect(p, by, src); };
  return lua_yield(L, 0);
}
// Duel.GetDownLog(p) — 이 턴 메인 페이즈에 다운 상태가 된 p의 카드(여러 번이면 여러 번, 표)
int d_GetDownLog(lua_State* L) {
  Duel& d = D(L);
  const auto& log = d.down_log_[check_player(L, 1)];
  lua_createtable(L, static_cast<int>(log.size()), 0);
  for (size_t i = 0; i < log.size(); ++i) {
    push_card(L, log[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  return 1;
}
// c:GetResonaMaterials() — 이 레조나가 마지막으로 출현 조건으로 트래시에 둔 카드의 cid 표
int c_GetResonaMaterials(lua_State* L) {
  Duel& d = D(L);
  const auto it = d.resona_mats_.find(check_card(L, 1));
  lua_newtable(L);
  if (it != d.resona_mats_.end())
    for (size_t i = 0; i < it->second.size(); ++i) {
      lua_pushinteger(L, it->second[i]);
      lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
    }
  return 1;
}
// Duel.IsExtraTurn() — 지금 턴이 효과로 추가된 턴인가
int d_IsExtraTurn(lua_State* L) { lua_pushboolean(L, D(L).extra_turn_now_); return 1; }
// Duel.AddAttackPhase() — 「追加のアタックフェイズを加える」: 이 턴의 어택 페이즈 뒤에 하나 더 / Duel.IsExtraAttackPhase() — 지금 어택 페이즈가 그것인가
int d_AddAttackPhase(lua_State* L) { ++D(L).extra_attack_phases_; return 0; }
int d_IsExtraAttackPhase(lua_State* L) { lua_pushboolean(L, D(L).extra_attack_now_); return 1; }
// Duel.EndAttackPhase() — 「このアタックフェイズを終了する」: 남은 어택 스텝 없이 어택 페이즈를 끝낸다
int d_EndAttackPhase(lua_State* L) { D(L).end_attack_requested_ = true; return 0; }
// Duel.GetBanishedCount(p) — 이 턴에 바니시된 p의 시그니 수
int d_GetBanishedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].banished_this_turn);
  return 1;
}
// Duel.FireLifeBurst(c) — 그 카드의 라이프 버스트를 발동시킨다(체크 존에 둔 뒤)
int d_FireLifeBurst(lua_State* L) {
  D(L).fire_lifeburst(check_card(L, 1), lua_isnoneornil(L, 2) ? kNoPlayer : check_player(L, 2));
  return 0;
}
// c:GetCrossPartners() — 크로스 조건의 짝 cid 표
int c_GetCrossPartners(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  lua_newtable(L);
  int i = 0;
  d.effects.for_each([&](Effect& e) {
    if (e.handler == c && e.code == EFFECT_CROSS) {
      lua_pushinteger(L, e.value);
      lua_rawseti(L, -2, ++i);
    }
  });
  return 1;
}
// Duel.ExtraTurn(p) — 「このターンの次に、追加の１ターンを得る」
int d_ExtraTurn(lua_State* L) { ++D(L).players[check_player(L, 1)].extra_turns; return 0; }
// Duel.EndTurn() — 「このターンを終了する」(지금 효과를 처리한 뒤 룰 처리로)
int d_EndTurn(lua_State* L) { D(L).request_end_turn(); return 0; }
// c:HasAbility() — 지금 능력을 하나라도 가졌는가(「能力を持たないシグニ」)
int c_HasAbility(lua_State* L) {
  lua_pushboolean(L, D(L).has_ability(check_card(L, 1)));
  return 1;
}
// Duel.OpenTrap(c) — 【トラップ】을 표면으로 하고 《トラップアイコン》을 발동시킨다(지금 효과를 처리한 뒤에)
int d_OpenTrap(lua_State* L) { D(L).open_trap(check_card(L, 1)); return 0; }
// Duel.FireTrapIcon(c) — 장의 시그니의 《トラップアイコン》을 발동시킨다(그 시그니는 장에 남는다). 없으면 false
int d_FireTrapIcon(lua_State* L) { lua_pushboolean(L, D(L).fire_trap_icon(check_card(L, 1))); return 1; }
// Duel.GetTrap(zone) — 그 존의 【トラップ】(없으면 nil)
int d_GetTrap(lua_State* L) { push_card(L, D(L).state.zones.get(check_zone(L, 1)).layer(kLayerTrap)); return 1; }
// c:HasTrapIcon(printed_only) — 《トラップアイコン》을 가졌다(printed_only면 인쇄된 것만. 「《トラップアイコン》を持たない…は…を得る」)
int c_HasTrapIcon(lua_State* L) {
  lua_pushboolean(L, D(L).trap_ability(check_card(L, 1), lua_toboolean(L, 2)) != kNoEffect);
  return 1;
}
// Duel.Rearrange(chooser, p, trap) — p의 모든 시그니(trap이면 【トラップ】)를 chooser가 好きなように配置し直す
int d_Rearrange(lua_State* L) {
  Duel& d = D(L);
  const PlayerId chooser = check_player(L, 1), p = check_player(L, 2);
  const bool trap = lua_toboolean(L, 3);
  d.lua_task = [&d, chooser, p, trap]() { return d.rearrange(chooser, p, trap); };
  return lua_yield(L, 0);
}
// Duel.GetAttacker() — 지금 어택하고 있는 카드(없으면 nil)
int d_GetAttacker(lua_State* L) {
  push_card(L, D(L).attacking);
  return 1;
}
// Duel.FireTrapOf(c, src) — c가 src의 트랩 능력을 얻어 바로 발동한다(WX17-029)
int d_FireTrapOf(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1), src = check_card(L, 2);
  d.lua_task = [&d, c, src]() { return d.fire_trap_of(c, src); };
  return lua_yield(L, 0);
}
// Duel.PayEna(p, cost) — 효과 처리 중에 에나 코스트를 낸다(「《無》を支払ってもよい」). 낼 수 없으면 false
int d_PayEna(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const std::string cost = luaL_checkstring(L, 2);
  if (!d.can_pay(p, cost)) {
    lua_pushboolean(L, false);
    return 1;
  }
  d.lua_task = [&d, p, cost]() { return d.pay_by_effect(p, cost); };
  return lua_yield(L, 0);
}
// Duel.CanPutAll(g, p) — 이 시그니들을 한꺼번에 장에 낼 수 있는가
int d_CanPutAll(lua_State* L) { lua_pushboolean(L, D(L).can_put_all(cards_arg(L, 1), check_player(L, 2))); return 1; }
// Duel.CanPutInstead(y, x) — 장의 x 대신 y를 그 존에 낼 수 있는가(「場所を入れ替える」. 라이즈는 못 낸다)
int d_CanPutInstead(lua_State* L) { lua_pushboolean(L, D(L).can_put_instead(check_card(L, 1), check_card(L, 2))); return 1; }
// Duel.GetAttackDrawCount(p) — 이 턴의 어택 페이즈에 p가 뽑은 장수
int d_GetAttackDrawCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].drawn_attack_this_turn);
  return 1;
}
// Duel.GetCutinSpell() — 스펠 컷인 중이면 그 스펠(없으면 nil) / Duel.NegateSpell() — 그 효과를 打ち消す
ActCtx* cutin_spell(Duel& d) {
  for (size_t i = d.chain.size(); i-- > 1;)
    if (d.chain[i - 1].card != kNoCard && (d.data(d.state.cards.get(d.chain[i - 1].card).cid).type & (TYPE_SPELL | TYPE_PIECE))) return &d.chain[i - 1];
  return nullptr;
}
// Duel.GetCutinSpell([tp]) — 컷인 대상 스펠·피스. tp를 주면 체인 맨 위까지 보고 tp가 아닌 플레이어의 것(컷인 창에서 조건을 볼 때도 찾는다)
int d_GetCutinSpell(lua_State* L) {
  Duel& d = D(L);
  if (!lua_isnoneornil(L, 1)) {
    const auto tp = static_cast<PlayerId>(luaL_checkinteger(L, 1));
    for (size_t i = d.chain.size(); i-- > 0;)
      if (d.chain[i].card != kNoCard && d.chain[i].player != tp && (d.data(d.state.cards.get(d.chain[i].card).cid).type & (TYPE_SPELL | TYPE_PIECE))) {
        push_card(L, d.chain[i].card);
        return 1;
      }
    push_card(L, kNoCard);
    return 1;
  }
  const ActCtx* s = cutin_spell(d);
  push_card(L, s ? s->card : kNoCard);
  return 1;
}
int d_NegateSpell(lua_State* L) {
  ActCtx* s = cutin_spell(D(L));
  // 「対戦相手の効果によって打ち消されない」(WX04-008)
  if (s && s->no_negate && reason_player(D(L)) != s->player) s = nullptr;
  if (s) s->negated = true;
  if (s && lua_toboolean(L, 1)) s->bounce = reason_effect(D(L));  // 「それをトラッシュから手札に戻す」
  if (s && lua_toboolean(L, 2)) s->recast = reason_player(D(L));  // 트래시에 놓인 뒤 그 플레이어가 공짜로 써도 된다
  lua_pushboolean(L, s != nullptr);
  return 1;
}
// c:GetCostTotal() — 카드에 적힌 에나 코스트의 합계
int c_GetCostTotal(lua_State* L) {
  Duel& d = D(L);
  const std::string& cost = d.data(d.state.cards.get(check_card(L, 1)).cid).cost_ena;
  lua_pushinteger(L, std::count(cost.begin(), cost.end(), '{'));
  return 1;
}
// c:GetEnaCost() — 인쇄된 에나 코스트 문자열('{W}{W}{C}', 루리그는 그로우 코스트)
int c_GetEnaCost(lua_State* L) {
  Duel& d = D(L);
  lua_pushstring(L, d.data(d.state.cards.get(check_card(L, 1)).cid).cost_ena.c_str());
  return 1;
}
// Duel.AnnounceCard(p) — 카드명 선언 → cid. c:IsCardName(cid) — 그 이름인가(동명 취급 포함)
int d_AnnounceCard(lua_State* L) {
  Duel& d = D(L);
  Request r;
  r.type = ReqType::SelectOption;
  r.player = check_player(L, 1);
  r.hint = HINT_ANNOUNCE;
  for (CardIdx i = 0; i < static_cast<CardIdx>(d.state.cards.size()); ++i) {
    const Card& c = d.state.cards.get(i);
    if (c.owner == r.player && std::find(r.options.begin(), r.options.end(), c.cid) == r.options.end()) r.options.push_back(c.cid);
  }
  r.accept = [&d](uint32_t cid) { return d.has_data(cid); };
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    lua_pushinteger(T, res.picks[0]);
    return 1;
  };
  return lua_yield(L, 0);
}
// Duel.AnnounceClass(p, full) → 선언한 클래스 코드(「クラス１つを宣言する」). 선택지는 이 대전의 카드가 가진 클래스.
// full이 아니면 種族만(＜天使＞ = ＜精像：天使＞·＜奏像：天使＞ 모두, PR-Di027 FAQ), full이면 「：」 앞까지(「宣言されたクラスを得る」 WX25-P1-058 FAQ 1). 種族 없는 클래스는 그대로
int d_AnnounceClass(lua_State* L) {
  Duel& d = D(L);
  Request r;
  r.type = ReqType::SelectOption;
  r.player = check_player(L, 1);
  r.hint = HINT_CLASS;
  const bool full = lua_toboolean(L, 2);
  for (CardIdx i = 0; i < static_cast<CardIdx>(d.state.cards.size()); ++i)
    for (uint32_t code : d.data(d.state.cards.get(i).cid).classes) {
      const uint32_t v = full || !class_race(code) ? code : class_code(0, class_race(code));
      if (std::find(r.options.begin(), r.options.end(), v) == r.options.end()) r.options.push_back(v);
    }
  std::sort(r.options.begin(), r.options.end());
  luaL_argcheck(L, !r.options.empty(), 1, "선언할 클래스가 없음");
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    lua_pushinteger(T, res.picks[0]);
    return 1;
  };
  return lua_yield(L, 0);
}
int c_IsCardName(lua_State* L) {
  Duel& d = D(L);
  auto key = [&](Cid cid) { const Cid a = d.data(cid).alias; return a ? a : cid; };
  const CardIdx c = check_card(L, 1);
  const Cid want = check_u32(L, 2);
  // 「すべてのルリグのカード名を得る」(WX25-P3-037)
  if (d.all_lrig_names(c) && (d.data(want).type & TYPE_LRIG)) {
    lua_pushboolean(L, true);
    return 1;
  }
  const auto keys = d.name_keys(c);
  lua_pushboolean(L, std::find(keys.begin(), keys.end(), key(want)) != keys.end());
  return 1;
}
// Duel.GetLeaveGuards(c, reason) → 장을 떠나려는 c를 대신할 수 있는 효과의 표(EFFECT_LEAVE_GUARD).
// label 3(「このシグニが場を離れる場合」)은 원인을 가리지 않는다(코스트도, 사용자 결정 2026-12-14). 그 밖은 상대의 효과로 떠날 때만(「対戦相手の効果によって」)
int d_GetLeaveGuards(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const uint32_t reason = lua_isnoneornil(L, 2) ? REASON_EFFECT : check_u32(L, 2);
  lua_newtable(L);
  if (!d.effects.seen(EFFECT_LEAVE_GUARD) || !(d.location_of(c) & LOCATION_SZONE)) return 1;
  if (std::find(d.guarding_.begin(), d.guarding_.end(), c) != d.guarding_.end()) return 1;  // 그 카드의 떠남 대체를 처리하는 중
  const bool by_opp = (reason & REASON_EFFECT) && !(reason & REASON_COST) && !d.chain.empty() && d.chain.back().player != d.state.cards.get(c).controller;
  lua_Integer n = 0;
  for (EffectId id : d.leave_guards(c)) {
    if (d.effects.get(id)->label != 3 && !by_opp) continue;
    push_effect(L, id);
    lua_rawseti(L, -2, ++n);
  }
  return 1;
}
// Duel.Ride(c) — c의 컨트롤러의 센터 루리그가 턴 종료 시까지 c에 탄다(갈아탄다) / c:IsDrive() — ドライブ状態
int d_Ride(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  d.ride_on(d.state.cards.get(c).controller, c, lua_toboolean(L, 2));
  return 0;
}
// c:HasAttacked() — 이 턴에 어택했는가
int c_HasAttacked(lua_State* L) { lua_pushboolean(L, D(L).attacked_this_turn(check_card(L, 1))); return 1; }
int c_IsDrive(lua_State* L) { lua_pushboolean(L, D(L).is_drive(check_card(L, 1))); return 1; }
// Duel.PutKey(c, p) — 효과로 키를 장에(코스트 없이). 있던 키는 루리그 트래시로
int d_PutKey(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = lua_isnoneornil(L, 2) ? reason_player(d) : check_player(L, 2);
  lua_pushboolean(L, d.put_key(p, check_card(L, 1), REASON_EFFECT, reason_effect(d)));
  return 1;
}
// Duel.NegateAttack() — 지금 어택을 무효로 한다(배틀·데미지·가드가 없다)
int d_NegateAttack(lua_State* L) {
  Duel& d = D(L);
  const PlayerId rp = reason_player(d);
  if (d.attacking != kNoCard && (d.type_of(d.attacking) & TYPE_SIGNI) && rp != kNoPlayer && d.player_affected(rp, EFFECT_NO_ATTACK_NEGATE)) return 0;
  // 카드에 건 것: 「このシグニのアタックは対戦相手の効果によって無効にならない」(WX25-P3-057)
  if (d.attacking != kNoCard && rp != kNoPlayer && rp != d.state.cards.get(d.attacking).controller && d.has_keyword(d.attacking, EFFECT_NO_ATTACK_NEGATE)) return 0;
  if (!d.attack_negated) {
    d.attack_negated = true;
    Event ev;
    ev.code = EVENT_NEGATED;
    ev.player = d.turn_player;
    ev.reason_player = reason_player(d);
    d.raise(ev);
  }
  return 0;
}
// Duel.GetDeckbottomGroup(p, n) — 덱 아래 n장(맨 아래가 첫째)
int d_GetDeckbottomGroup(lua_State* L) {
  Duel& d = D(L);
  const auto& deck = d.state.zones.get(d.state.zones.find(check_player(L, 1), ZoneKind::MainDeck)).cards;
  const size_t n = std::min(deck.size(), check_count(L, 2));
  push_group(L, std::vector<CardIdx>(deck.begin(), deck.begin() + static_cast<std::ptrdiff_t>(n)));
  return 1;
}
// Duel.SkipTurn(p) — 다음 p의 턴을 건너뛴다
int d_SkipTurn(lua_State* L) {
  ++D(L).players[check_player(L, 1)].skip_turns;
  return 0;
}
int e_SetTiming(lua_State* L) { check_effect(L, 1).timing = check_u32(L, 2); return 0; }
int e_SetCoinCost(lua_State* L) { check_effect(L, 1).coin_cost = check_u32(L, 2); return 0; }
int e_SetExceedCost(lua_State* L) { check_effect(L, 1).exceed = check_u32(L, 2); return 0; }
int e_SetEncore(lua_State* L) { check_effect(L, 1).encore = check_u32(L, 2); return 0; }
// e:SetEncoreCost("{B}") 또는 e:SetEncoreCost(function(e,tp,...,chk)) — chk==0이면 낼 수 있는가, 아니면 낸다
int e_SetEncoreCost(lua_State* L) {
  Effect& e = check_effect(L, 1);
  if (lua_isfunction(L, 2)) e.encore_ref = ref_function(L, 2, e.encore_ref);
  else e.encore_cost = luaL_checkstring(L, 2);
  return 0;
}
// e:SetBet(n[, max]) — ベット 코인 n개. max가 있으면 n~max 중에서 고른다(「好きな枚数」은 큰 수)
int e_SetBet(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.bet = check_u32(L, 2);
  e.bet_max = lua_isnoneornil(L, 3) ? 0 : check_u32(L, 3);
  return 0;
}
// e:SetBetCost("{G}") — ベット하면 사용 코스트가 이 에나 코스트로 바뀐다(WDK08-Y06)
int e_SetBetCost(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.has_bet_cost = true;
  e.bet_cost = luaL_checkstring(L, 2);
  return 0;
}

// Duel.IsBet() → 처리 중인 아츠를 ベット해서 썼는가(용어집: ベット)
int d_IsBet(lua_State* L) {
  Duel& d = D(L);
  lua_pushboolean(L, !d.chain.empty() && d.chain.back().bet);
  return 1;
}
// Duel.GetBetCount() → 처리 중인 아츠에 ベット한 코인 수
int d_GetBetCount(lua_State* L) {
  Duel& d = D(L);
  lua_pushinteger(L, d.chain.empty() ? 0 : d.chain.back().bet_coins);
  return 1;
}

// 조건 함수에서는 지금 모으는 사건, 대상·처리에서는 트리거한 사건의 것
CardIdx event_source(Duel& d, CardIdx now) {
  return now != kNoCard || d.collecting || d.chain.empty() ? now : d.chain.back().event_source;
}
// Duel.GetUseCost() — SetDeclare 안에서: 지금 쓰는 카드의 사용 코스트(다른 카드의 감소까지 뺀 것)
int d_GetUseCost(lua_State* L) {
  Duel& d = D(L);
  lua_pushstring(L, d.chain.empty() ? "" : d.chain.back().base_cost.c_str());
  return 1;
}
// Duel.ReduceCost(cost, "{R}{C}", n) → 기호를 n번 뺀 코스트. 없는 기호는 빼지 않는다
int d_ReduceCost(lua_State* L) {
  std::string cost = luaL_checkstring(L, 1);
  const std::string sym = luaL_checkstring(L, 2);
  for (lua_Integer n = luaL_optinteger(L, 3, 1); n > 0; --n) cost = reduce_ena_cost(cost, sym);
  lua_pushstring(L, cost.c_str());
  return 1;
}
// Duel.GetRiser() — EVENT_RISEN의 대상·처리에서: 위에 놓인 시그니
int d_GetRiser(lua_State* L) { push_card(L, event_source(D(L), kNoCard)); return 1; }
// Duel.GetBanisher() — EVENT_BANISHED의 조건 함수에서: 바니시한 시그니(배틀·시그니의 능력). 없으면 nil
int d_GetBanisher(lua_State* L) { push_card(L, event_source(D(L), D(L).banisher)); return 1; }

// Duel.GetCrusher() — EVENT_CRUSHED의 조건 함수에서: 크러시한 시그니·루리그. 없으면 nil
int d_GetCrusher(lua_State* L) { push_card(L, event_source(D(L), D(L).crusher)); return 1; }
// Duel.GetBattleOpponent() — EVENT_BATTLE의 조건·처리에서: 배틀한 상대 시그니
int d_GetBattleOpponent(lua_State* L) { push_card(L, event_source(D(L), D(L).battler)); return 1; }
// c:HasTiming(TIMING_MAIN) — 아츠의 사용 타이밍에 그것이 있는가(EFFECT_ADD_TIMING 포함)
int c_HasTiming(lua_State* L) {
  lua_pushboolean(L, (D(L).timing_of(check_card(L, 1)) & check_u32(L, 2)) != 0);
  return 1;
}

// Duel.GetDiscardedCount(p) — 이 턴에 p가 버린 패의 장수(룰·코스트·출현 조건 포함)
int d_GetDiscardedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].discarded_this_turn);
  return 1;
}
// Duel.GetDiscardedThisTurn(p) — 이 턴에 p가 패에서 버린 카드(지금 어디 있든)
int d_GetDiscardedThisTurn(lua_State* L) {
  std::vector<CardIdx> list = D(L).players[check_player(L, 1)].discarded_cards_this_turn;
  std::sort(list.begin(), list.end());
  list.erase(std::unique(list.begin(), list.end()), list.end());
  push_group(L, list);
  return 1;
}
// Duel.GetDeckTrashedThisTurn(p) — 이 턴에 p의 덱에서 트래시에 놓인 카드(지금 어디 있든)
int d_GetDeckTrashedThisTurn(lua_State* L) {
  std::vector<CardIdx> list = D(L).players[check_player(L, 1)].deck_trashed_cards_this_turn;
  std::sort(list.begin(), list.end());
  list.erase(std::unique(list.begin(), list.end()), list.end());
  push_group(L, list);
  return 1;
}
// Duel.GetArtsUsedCount(p) — 이 턴에 p가 쓴 아츠 수
int d_GetArtsUsedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].arts_used_this_turn);
  return 1;
}
// Duel.GetUsedCards(p) — 이 턴에 p가 쓴 아츠·스펠·피스(지금 어디 있든)
int d_GetUsedCards(lua_State* L) {
  const auto& ps = D(L).players[check_player(L, 1)];
  push_group(L, lua_toboolean(L, 2) ? ps.used_this_game : ps.used_this_turn);
  return 1;
}
// Duel.GetPiecesUsedCount(p) — 이 턴에 p가 쓴 피스 수(「このターンにあなたがピースを使用していた場合」)
int d_GetPiecesUsedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].pieces_used_this_turn);
  return 1;
}
// Duel.GetCoinsPaid(p) — 이 턴에 p가 낸 《コインアイコン》 수(「このターンにあなたが《コインアイコン》を合計１枚以上支払っていた場合」)
int d_GetCoinsPaid(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].coins_paid_this_turn);
  return 1;
}
// Duel.GetRevivedCount(p) — 이 턴에 트래시에서 p의 장에 나온 시그니 수(「このターンにあなたのシグニが１体以上トラッシュから場に出ていた場合」)
int d_GetRevivedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].revived_this_turn);
  return 1;
}
int d_GetRefreshCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].refreshes_this_turn);
  return 1;
}
int d_GetSpellsUsedCount(lua_State* L) {
  lua_pushinteger(L, D(L).players[check_player(L, 1)].spells_used_this_turn);
  return 1;
}
// Duel.SetUseCost("{R}{R}{C}") — SetDeclare 안에서: 지금 쓰는 카드의 사용 코스트를 이것으로
int d_SetUseCost(lua_State* L) {
  Duel& d = D(L);
  if (d.chain.empty()) return luaL_error(L, "SetUseCost: 사용 선언 중이 아님");
  d.chain.back().use_cost = luaL_checkstring(L, 1);
  return 0;
}

// Duel.CanPayEna(p, "{W}") → 지금 그 에나 코스트를 낼 수 있는가
int d_CanPayEna(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  lua_pushboolean(L, d.can_pay(p, luaL_checkstring(L, 2)));
  return 1;
}

// Duel.SelectEnaCost(p, "{W}") → p가 낼 에나 카드(색이 맞게). 「《白》を支払ってもよい」는 SelectYesNo 뒤에 쓰고,
// 고른 카드는 Duel.SendToTrash(g, REASON_COST)로 낸다
int d_SelectEnaCost(lua_State* L) {
  Duel& d = D(L);
  const PlayerId p = check_player(L, 1);
  const auto sym = parse_ena_cost(luaL_checkstring(L, 2));
  const auto& ena = d.state.zones.get(d.state.zones.find(p, ZoneKind::Ena)).cards;
  if (sym.empty() || ena.size() < sym.size()) {
    push_group(L, {});
    return 1;
  }
  Request r;
  r.type = ReqType::SelectCards;
  r.player = p;
  r.hint = HINT_PAY_ENA;
  r.options.assign(ena.begin(), ena.end());
  r.min = r.max = static_cast<uint32_t>(sym.size());
  r.check = [&d, sym](const std::vector<uint32_t>& picks, Retry& why) {
    std::vector<uint8_t> colors;
    for (uint32_t c : picks) colors.push_back(d.pay_color(c));
    if (ena_pays(sym, colors)) return true;
    why = {WX_RETRY_ENA_COLOR};
    return false;
  };
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    push_group(T, std::vector<CardIdx>(res.picks.begin(), res.picks.end()));
    return 1;
  };
  return lua_yield(L, 0);
}
int e_SetLabelObject(lua_State* L) { check_effect(L, 1).label_effect = check_effect(L, 2).id; return 0; }
int e_GetLabelObject(lua_State* L) { push_effect(L, check_effect(L, 1).label_effect); return 1; }
int c_IsLifeBurst(lua_State* L) { lua_pushboolean(L, D(L).has_burst(check_card(L, 1))); return 1; }
int c_IsCanAttack(lua_State* L) { lua_pushboolean(L, D(L).can_attack(check_card(L, 1))); return 1; }
int c_GetZone(lua_State* L) {
  const Card& c = D(L).state.cards.get(check_card(L, 1));
  if (c.zone == kNoZone || c.host != kNoCard)
    lua_pushnil(L);
  else
    lua_pushinteger(L, c.zone);
  return 1;
}
// c:GetPreviousZone() — 직전에 있던 존 번호(없으면 nil)
int c_GetPreviousZone(lua_State* L) {
  const ZoneId z = D(L).state.cards.get(check_card(L, 1)).prev_zone;
  if (z == kNoZone) lua_pushnil(L); else lua_pushinteger(L, z);
  return 1;
}
// Duel.GetFrontZone(zone) — 정면 존 번호(없으면 nil)
int d_GetFrontZone(lua_State* L) {
  const ZoneId f = D(L).state.zones.front(check_zone(L, 1));
  if (f == kNoZone) lua_pushnil(L); else lua_pushinteger(L, f);
  return 1;
}
int c_HasAcceIcon(lua_State* L) { lua_pushboolean(L, D(L).has_keyword(check_card(L, 1), EFFECT_ACCE)); return 1; }
// c:IsAcce() — アクセされている / c:IsPreviousAcce() — 장을 떠날 때 アクセされていた / c:GetAcceHost() — 【アクセ】로 붙어 있는 시그니(없으면 nil)
int c_IsAcce(lua_State* L) { lua_pushboolean(L, D(L).state.has_acce(check_card(L, 1))); return 1; }
// c:GetAcceCount() — 붙은 【アクセ】 장수 / c:CanAcce() — 【アクセ】를 하나 더 붙일 수 있다 / c:GetAcceGroup() — 붙은 【アクセ】
int c_GetAcceCount(lua_State* L) { lua_pushinteger(L, static_cast<lua_Integer>(D(L).state.acce_count(check_card(L, 1)))); return 1; }
int c_CanAcce(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  lua_pushboolean(L, d.state.acce_count(c) < d.acce_cap(c));
  return 1;
}
int c_GetAcceGroup(lua_State* L) {
  Duel& d = D(L);
  std::vector<CardIdx> out;
  for (CardIdx a : d.state.cards.get(check_card(L, 1)).attached)
    if (d.state.cards.get(a).acce) out.push_back(a);
  push_group(L, out);
  return 1;
}
int c_IsPreviousAcce(lua_State* L) { lua_pushboolean(L, D(L).state.cards.get(check_card(L, 1)).prev_acce); return 1; }
// 傀儡状態: 주인이 아닌 플레이어의 장에 있다(WDK17-007)
int c_IsPuppet(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const Card& card = d.state.cards.get(c);
  lua_pushboolean(L, (d.location_of(c) & LOCATION_FIELD) && card.host == kNoCard && card.controller != card.owner);
  return 1;
}
// c:IsSetCard(SET_X): 「カード名に《X》を含む」 카드군인가(지금 텍스트의 카드 데이터. 유프로의 SetCard처럼 아래 12비트가 같고 위 비트를 포함)
int c_IsSetCard(lua_State* L) {
  Duel& d = D(L);
  const auto want = check_u32(L, 2);
  bool hit = false;
  for (uint32_t s : d.data(d.text_of(check_card(L, 1))).setcodes)
    hit |= (s & 0xfff) == (want & 0xfff) && (s & want) == want;
  lua_pushboolean(L, hit);
  return 1;
}
// c:IsLimitCond(LRIG_X): 한정 조건에 그 루리그 타입이 있다
int c_IsLimitCond(lua_State* L) {
  Duel& d = D(L);
  const auto& conds = d.data(d.text_of(check_card(L, 1))).limit_cond;
  lua_pushboolean(L, std::find(conds.begin(), conds.end(), static_cast<uint32_t>(luaL_checkinteger(L, 2))) != conds.end());
  return 1;
}
// c:IsLimitOk(p): p의 센터 루리그로 한정 조건이 맞는가(「限定条件…は無視しない」, WXK11-016)
int c_IsLimitOk(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const PlayerId p = check_player(L, 2);
  lua_pushboolean(L, d.limit_cond_ok(c, p) || d.player_affected(p, EFFECT_IGNORE_LIMIT));
  return 1;
}
// c:GetTriggerDescs(): 이 카드에 인쇄된 【自】 능력의 설명 번호 표
// c:GetTriggerDescs(prop, kind) — 인쇄된 트리거 능력의 설명 번호들. prop이면 그 속성(EFFECT_FLAG_EICHI 등)을, kind면 그 분류(ABILITY_AUTO 등)를 가진 것만
int c_GetTriggerDescs(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const uint32_t prop = static_cast<uint32_t>(luaL_optinteger(L, 2, 0));
  const uint32_t kind = static_cast<uint32_t>(luaL_optinteger(L, 3, 0));
  std::vector<uint32_t> out;
  d.effects.for_each([&](Effect& e) {
    if (e.handler == c && e.printed && e.is_trigger() && e.desc && (!prop || (e.property & prop)) && (!kind || (ability_type_of(e) & kind)) &&
        std::find(out.begin(), out.end(), e.desc) == out.end())
      out.push_back(e.desc);
  });
  lua_newtable(L);
  for (size_t i = 0; i < out.size(); ++i) {
    lua_pushinteger(L, out[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  return 1;
}
int c_IsPreviousCharm(lua_State* L) { lua_pushboolean(L, D(L).state.cards.get(check_card(L, 1)).prev_charm); return 1; }
// c:GetPreviousControler() — 직전에 있던 존의 주인(붙어 있던 카드는 붙은 시그니 쪽. 「対戦相手の場にある【チャーム】」)
int c_GetPreviousControler(lua_State* L) {
  Duel& d = D(L);
  const Card& card = d.state.cards.get(check_card(L, 1));
  lua_pushinteger(L, card.prev_zone != kNoZone ? d.state.zones.get(card.prev_zone).owner : card.owner);
  return 1;
}
// c:IsPreviousAcceCard() — 직전에 【アクセ】로 붙어 있었다(「【アクセ】がトラッシュに置かれたとき」)
int c_IsPreviousAcceCard(lua_State* L) { lua_pushboolean(L, D(L).state.cards.get(check_card(L, 1)).prev_acce_card); return 1; }
// Duel.LoseGranted(c) — 「効果によって得ている能力を失う」(SPK01-13 ⑤): 지금 효과로 붙어 있는 능력을 없앤다. 뒤에 얻는 것은 얻는다(FAQ 5)
int d_LoseGranted(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const ObjId oid = d.state.cards.get(c).oid;
  std::vector<EffectId> gone;
  d.effects.for_each([&](Effect& e) {
    if (e.granted && e.handler == c && e.bind_oid == oid) gone.push_back(e.id);
  });
  for (EffectId id : gone) d.delete_effect(id);
  d.lose_gained(c);
  return 0;
}
// Duel.AddCraft(cid, p) — 「ルリグデッキに《…》１枚を加える」(クラフト, WXK01-042). 만든 카드
int d_AddCraft(lua_State* L) {
  Duel& d = D(L);
  const Cid cid = static_cast<Cid>(luaL_checkinteger(L, 1));
  const PlayerId p = check_player(L, 2);
  if (d.data(cid).type == 0) return 0;  // DB에 없다
  push_card(L, d.new_card(cid, p, d.state.zones.find(p, ZoneKind::LrigDeck)));
  return 1;
}
// c:IsEnteredThisTurn() — 이 턴에 장에 나왔다(WXK01-045)
// c:IsEnteredThisTurn([p]) — p를 주면 「このターンにpの効果によって場に出ていた」
// c:GetCheckOrder() → 이 턴에 크러시로 체크 존에 놓인 라이프 클로스면 그 턴의 몇 번째(1부터), 아니면 0
int c_GetCheckOrder(lua_State* L) {
  Duel& d = D(L);
  const Card& card = d.state.cards.get(check_card(L, 1));
  lua_pushinteger(L, card.check_turn == static_cast<uint32_t>(d.turn_count) + 1 ? card.check_order : 0);
  return 1;
}
int c_IsEnteredThisTurn(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  const Card& card = d.state.cards.get(c);
  bool ok = (d.location_of(c) & LOCATION_FIELD) && card.enter_turn == static_cast<uint32_t>(d.turn_count) + 1;
  if (ok && !lua_isnoneornil(L, 2)) ok = card.enter_by == check_player(L, 2);
  lua_pushboolean(L, ok);
  return 1;
}
// c:IsAdjacent(x) — 두 카드가 인접한 존에 있다(존 레지스트리의 링크. 「このシグニと隣接する」)
int c_IsAdjacent(lua_State* L) {
  Duel& d = D(L);
  const ZoneId a = d.state.cards.get(check_card(L, 1)).zone, b = d.state.cards.get(check_card(L, 2)).zone;
  bool adj = false;
  if (a != kNoZone && b != kNoZone)
    for (ZoneId z : d.state.zones.adjacent(a)) adj |= z == b;
  lua_pushboolean(L, adj);
  return 1;
}
// Duel.SuppressOpponent() — 「ターン終了時まで、現在影響している対戦相手のすべての効果は何もしない」(WXK02-001 イノセンス)
int d_SuppressOpponent(lua_State* L) {
  Duel& d = D(L);
  d.suppress_opponent_effects(reason_player(d), RESET_PHASE | PHASE_END);
  return 0;
}
// Duel.GetDrawCount(p) — 이 턴에 p가 드로 페이즈 이외에 뽑은 장수 / Duel.GetBouncedCount() — 이 턴에 장에서 패로 돌아간 시그니 수
int d_GetDrawCount(lua_State* L) { lua_pushinteger(L, D(L).players[check_player(L, 1)].drawn_nonphase_this_turn); return 1; }
// Duel.GetAttackCount() — 이 턴의 어택 횟수(지금 어택 포함)
// Duel.EndMainPhase() — 「このメインフェイズを終了する」
int d_EndMainPhase(lua_State* L) { D(L).request_end_main(); return 0; }
int d_GetAttackCount(lua_State* L) { lua_pushinteger(L, D(L).attacks_this_turn_); return 1; }
int d_GetBouncedCount(lua_State* L) { lua_pushinteger(L, D(L).bounced_this_turn_); return 1; }
// c:GetLimit() — 루리그의 지금 리미트 / c:GetCoinCost() — 인쇄된 코인 코스트(키)
int c_GetLimit(lua_State* L) { lua_pushinteger(L, D(L).limit_of(check_card(L, 1))); return 1; }
int c_GetCoinCost(lua_State* L) {
  Duel& d = D(L);
  lua_pushinteger(L, d.data(d.text_of(check_card(L, 1))).cost_coin);
  return 1;
}
// Duel.Unride(p) — 「センタールリグはすべてのシグニから降りる」(WXK03-036): 드라이브 상태가 아니게 된다
int d_Unride(lua_State* L) {
  D(L).players[check_player(L, 1)].rides.clear();
  return 0;
}
// c:IsDiscardedThisTurn() — 이 턴에 패에서 버려져 지금 그곳에 있다(SPK01-12)
int c_IsDiscardedThisTurn(lua_State* L) {
  Duel& d = D(L);
  lua_pushboolean(L, d.state.cards.get(check_card(L, 1)).discard_turn == static_cast<uint32_t>(d.turn_count) + 1);
  return 1;
}
int c_IsPreviousInfected(lua_State* L) { lua_pushboolean(L, D(L).state.cards.get(check_card(L, 1)).prev_infected); return 1; }
// c:GetSearchRevealCost() — EFFECT_SEARCH_REVEAL의 코스트(없으면 "")
int c_GetSearchRevealCost(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  std::string cost;
  d.effects.for_each([&](Effect& e) {
    if (cost.empty() && e.handler == c && e.code == EFFECT_SEARCH_REVEAL) cost = e.ena_cost;
  });
  lua_pushstring(L, cost.c_str());
  return 1;
}
// c:GetFieldID() — 지금 객체의 번호(영역을 옮기면 바뀐다. 「この上の【貯菌】」처럼 그 객체에만 남는 것)
int c_GetFieldID(lua_State* L) { lua_pushinteger(L, D(L).state.cards.get(check_card(L, 1)).oid); return 1; }
// c:IsPreviousCross() — 장을 떠날 때 크로스 상태였는가
// c:IsPreviousCharmed() — 장을 떠날 때 【チャーム】이 붙어 있었다
int c_IsPreviousCharmed(lua_State* L) { lua_pushboolean(L, D(L).state.cards.get(check_card(L, 1)).prev_charmed); return 1; }
// c:GetPreviousPower() — 장을 떠나기 직전의 파워
int c_GetPreviousPower(lua_State* L) { lua_pushinteger(L, D(L).state.cards.get(check_card(L, 1)).prev_power); return 1; }
int c_IsPreviousCross(lua_State* L) { lua_pushboolean(L, D(L).state.cards.get(check_card(L, 1)).prev_cross); return 1; }
// c:GetHost() — c가 아래에 있는 카드(「このカードの上にある」). 아래가 아니면 nil
int c_GetHost(lua_State* L) {
  Duel& d = D(L);
  const CardIdx c = check_card(L, 1);
  push_card(L, (d.location_of(c) & (LOCATION_UNDER | LOCATION_SOUL)) ? d.state.cards.get(c).host : kNoCard);
  return 1;
}
// c:WasUnder(h) — h가 마지막으로 장을 떠날 때 c가 그 아래에 있었다(「このシグニの下にあった」)
int c_WasUnder(lua_State* L) {
  Duel& d = D(L);
  const Card& c = d.state.cards.get(check_card(L, 1));
  const CardIdx h = check_card(L, 2);
  lua_pushboolean(L, c.was_under == h && c.was_under_oid == d.state.cards.get(h).prev_oid);
  return 1;
}
int c_GetAcceHost(lua_State* L) {
  const Card& c = D(L).state.cards.get(check_card(L, 1));
  push_card(L, c.acce ? c.host : kNoCard);
  return 1;
}
// Duel.Acce(c, host) — c를 host의 【アクセ】로. 이미 붙어 있거나 장을 떠났으면 false
int d_Soul(lua_State* L) { lua_pushboolean(L, D(L).attach_soul(check_card(L, 1), check_card(L, 2))); return 1; }
int c_GetSoul(lua_State* L) { push_card(L, D(L).state.soul_of(check_card(L, 1))); return 1; }
// 붙은 카드(【アクセ】·【チャーム】·【ソウル】 등). 용어집: 付けられるカード
int c_GetAttachedGroup(lua_State* L) {
  const std::vector<CardIdx> a = D(L).state.cards.get(check_card(L, 1)).attached;
  push_group(L, a);
  return 1;
}
int d_Acce(lua_State* L) { lua_pushboolean(L, D(L).attach_acce(check_card(L, 1), check_card(L, 2))); return 1; }
int c_HasRiseIcon(lua_State* L) { lua_pushboolean(L, D(L).has_rise(check_card(L, 1))); return 1; }
// c:IsInZone("signi_center") — 그 이름의 존에 있는가(「中央のシグニゾーンにある」)
int c_IsInZone(lua_State* L) {
  const Card& c = D(L).state.cards.get(check_card(L, 1));
  lua_pushboolean(L, c.zone != kNoZone && c.host == kNoCard && D(L).state.zones.get(c.zone).name == luaL_checkstring(L, 2));
  return 1;
}
// c:GetFrontCard() — 정면 존의 시그니(없으면 nil). 존 레지스트리의 정면 링크를 쓴다
int c_GetFrontCard(lua_State* L) {
  Duel& d = D(L);
  const Card& c = d.state.cards.get(check_card(L, 1));
  const ZoneId f = c.zone == kNoZone || c.host != kNoCard ? kNoZone : d.state.zones.front(c.zone);
  push_card(L, f == kNoZone ? kNoCard : d.occupant(f));
  return 1;
}
// e:SetCountLimit(n, game) — 《ターン1回》(n=1), game이면 《ゲーム1回》
int e_SetCountLimit(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.count_limit = check_u32(L, 2);
  e.count_game = lua_toboolean(L, 3);
  return 0;
}
int e_SetEnaCost(lua_State* L) { check_effect(L, 1).ena_cost = luaL_checkstring(L, 2); return 0; }
int e_SetCost(lua_State* L) {
  Effect& e = check_effect(L, 1);
  e.cost_ref = ref_function(L, 2, e.cost_ref);
  return 0;
}

// Duel.GetTurnCount() — 지금이 게임의 몇 번째 턴인가(1부터)
int d_GetTurnCount(lua_State* L) { lua_pushinteger(L, D(L).turn_count); return 1; }
int d_GetTurnPlayer(lua_State* L) {
  lua_pushinteger(L, D(L).turn_player);
  return 1;
}

// 선택 요청: 요청을 걸어 두고 코루틴을 멈춘다. 응답은 lua_reply가 Lua 값으로 바꿔 돌려준다.
int d_SelectYesNo(lua_State* L) {
  Duel& d = D(L);
  Request r;
  r.type = ReqType::YesNo;
  r.player = check_player(L, 1);
  r.hint = HINT_SCRIPT;
  r.options = {0, 1};
  // SelectYesNo(p, card, desc): 처리 중인 효과가 아닌 카드의 것을 물을 때
  if (!lua_isnoneornil(L, 2)) r.source = check_card(L, 2);
  if (!lua_isnoneornil(L, 3)) r.source_desc = check_u32(L, 3);
  d.lua_request = std::move(r);
  d.lua_reply = [](lua_State* T, const Response& res) {
    lua_pushboolean(T, res.picks[0] == 1);
    return 1;
  };
  return lua_yield(L, 0);
}

int d_RegisterEffect(lua_State* L) {
  Effect& e = check_effect(L, 1);
  D(L).register_player_effect(e.id, check_player(L, 2));
  return 0;
}

void set_funcs(lua_State* L, const char* global, const luaL_Reg* funcs) {
  lua_newtable(L);
  luaL_setfuncs(L, funcs, 0);
  lua_setglobal(L, global);
}

// 효과 처리 기록(wx_set_trace)을 남기는 Duel 함수: 카드에 무언가를 하는 것. 인자의 카드·묶음(Group) 카드마다 한 번,
// 카드가 없으면 한 번 알린 뒤 원래 함수를 부른다(원래 함수가 yield해도 같은 호출 프레임이라 그대로 이어진다)
const char* const kTraced[] = {
    "Banish", "SendToTrash", "SendToHand", "SendToEna", "SendToDeckBottom", "SendToDeckPosition", "SendToDeckShuffle",
    "SendToLife", "SendToCheck", "SendToLrigDeck", "SendToLrigTrash", "ReturnLrig", "PutOnField", "PutOnFieldAttacking",
    "Down", "Up", "Freeze", "Exclude", "PutUnder", "Soul", "AttachFaceDown", "Acce", "Charm", "MoveSigni", "ChangeControl", "SwapSigni",
    "BecomeCopy", "LoseAbility", "Flip", "Beat", "RevealCards", "ConfirmCards", "Draw", "EnaCharge", "Damage", "Crush"};

int traced_call(lua_State* L) {
  Duel& d = D(L);
  if (d.trace && !d.chain.empty()) {
    const char* name = lua_tostring(L, lua_upvalueindex(2));
    bool any = false;
    const int top = lua_gettop(L);
    for (int i = 1; i <= top; ++i) {
      if (auto* u = static_cast<CardUD*>(luaL_testudata(L, i, kCardMeta))) {
        d.trace_card(name, u->idx);
        any = true;
      } else if (lua_type(L, i) == LUA_TTABLE) {
        for (lua_Integer k = 1;; ++k) {
          lua_rawgeti(L, i, k);
          auto* g = static_cast<CardUD*>(luaL_testudata(L, -1, kCardMeta));
          const bool end = lua_isnil(L, -1);
          if (g) {
            d.trace_card(name, g->idx);
            any = true;
          }
          lua_pop(L, 1);
          if (end) break;
        }
      }
    }
    if (!any) d.trace_card(name, kNoCard);
  }
  return lua_tocfunction(L, lua_upvalueindex(1))(L);
}

void wrap_traced(lua_State* L) {
  lua_getglobal(L, "Duel");
  for (const char* name : kTraced) {
    lua_getfield(L, -1, name);
    lua_CFunction f = lua_tocfunction(L, -1);
    lua_pop(L, 1);
    if (!f) continue;
    lua_pushcfunction(L, f);
    lua_pushstring(L, name);
    lua_pushcclosure(L, traced_call, 2);
    lua_setfield(L, -2, name);
  }
  lua_pop(L, 1);
}

void make_meta(lua_State* L, const char* meta, const char* methods) {
  luaL_newmetatable(L, meta);
  lua_getglobal(L, methods);
  lua_setfield(L, -2, "__index");
  lua_pop(L, 1);
}

// Group(유프로식 카드 묶음)과 트리거 처리용 래퍼. 단순한 것은 Lua로 둔다.
const char* kPrelude = R"(
Group = {}
Group.__index = Group
function Group.CreateGroup(...)
  local g = setmetatable({}, Group)
  for _, c in ipairs({...}) do g[#g + 1] = c end
  return g
end
function Group.GetCount(g) return #g end
function Group.GetFirst(g) return g[1] end
function Group.IsContains(g, c)
  for _, x in ipairs(g) do if x == c then return true end end
  return false
end
function Group.AddCard(g, c)
  if not g:IsContains(c) then g[#g + 1] = c end
  return g
end
function Group.Merge(g, o)
  for _, c in ipairs(o) do g:AddCard(c) end
  return g
end
function Group.Filter(g, f, ex, ...)
  local out = Group.CreateGroup()
  for _, x in ipairs(g) do
    if x ~= ex and f(x, ...) then out[#out + 1] = x end
  end
  return out
end
function Group.Iter(g)
  local i = 0
  return function() i = i + 1; return g[i] end
end

-- 트리거 처리: 선언(모드) → 대상(chk=1) → 처리. 코루틴 안에서 돌아 선택 요청 때 멈출 수 있다
function __wx_resolve(dc, tg, op, ...)
  local a = table.pack(...)
  if dc then dc(table.unpack(a, 1, a.n)) end
  if tg then
    a[a.n + 1] = 1
    tg(table.unpack(a, 1, a.n + 1))
  end
  if op then op(table.unpack(a, 1, a.n)) end
end
)";

struct Const {
  const char* name;
  lua_Integer value;
};

#define WX_C(x) {#x, static_cast<lua_Integer>(x)}
const Const kConstants[] = {
    WX_C(EFFECT_TYPE_SINGLE), WX_C(EFFECT_TYPE_FIELD), WX_C(EFFECT_TYPE_ACTIVATE),
    WX_C(EFFECT_TYPE_IGNITION), WX_C(EFFECT_TYPE_TRIGGER_O), WX_C(EFFECT_TYPE_TRIGGER_F),
    WX_C(EFFECT_TYPE_LIFEBURST), WX_C(EFFECT_TYPE_TRAP), WX_C(LOCATION_TRAP), WX_C(EVENT_TRAP), WX_C(ABILITY_TRAP), WX_C(EFFECT_DOUBLE_BURST), WX_C(EFFECT_LEAVE_GUARD),
    WX_C(EFFECT_COPY), WX_C(EFFECT_CHANGE_COLOR), WX_C(EFFECT_ADD_COLOR), WX_C(EFFECT_ADD_CLASS),
    WX_C(EFFECT_CHANGE_LEVEL), WX_C(EFFECT_UPDATE_LEVEL), WX_C(EFFECT_UPDATE_LIMIT),
    WX_C(EFFECT_LOSE_ABILITY), WX_C(EFFECT_SET_POWER), WX_C(EFFECT_UPDATE_POWER), WX_C(EFFECT_MULTI_ENA),
    WX_C(EFFECT_ACCE), WX_C(EVENT_ARTS_HIT), WX_C(EFFECT_IGNORE_LIMIT), WX_C(EFFECT_NO_HAND_ADD), WX_C(EFFECT_NO_OPP_POWER), WX_C(EFFECT_NEGATE_NEXT_ATTACK), WX_C(EFFECT_REVEAL_PLUS), WX_C(EFFECT_NO_DOWN_BY_OPP), WX_C(EFFECT_SHADOW), WX_C(EFFECT_ATTACK_ZONE), WX_C(EFFECT_ADD_LRIG_TYPE), WX_C(EFFECT_CANNOT_LOSE), WX_C(EVENT_TO_LTRASH), WX_C(EVENT_SIGNI_MOVED), WX_C(EVENT_VIRUS_PLACED), WX_C(EVENT_BEAT), WX_C(EVENT_SHUFFLE), WX_C(EVENT_COIN_GAINED), WX_C(EVENT_COIN_PAID), WX_C(EFFECT_COIN_USE_LIMIT), WX_C(EFFECT_ADD_NAME), WX_C(EFFECT_CRUSH_SUBSTITUTE), WX_C(EFFECT_NO_BLOCK), WX_C(EFFECT_USE_FROM_TRASH), WX_C(EFFECT_REFRESH_LDECK), WX_C(EFFECT_TREAT_RESONA), WX_C(EVENT_EFFECT_PLAYED), WX_C(EFFECT_CRUSH_SWAP), WX_C(EFFECT_CRUSH_TO_TRASH), WX_C(EFFECT_NO_REFRESH), WX_C(EFFECT_ALL_NAMES), WX_C(EFFECT_IGNITION_COST_DOWN), WX_C(EFFECT_REDIRECT_ATTACK), WX_C(EFFECT_NO_SELF_DOWN_COST), WX_C(EFFECT_NO_DAMAGE_REPLACE), WX_C(EFFECT_ASSIST_GROW_UNDER), WX_C(EFFECT_TREAT_SIGNI), WX_C(EVENT_EFFECT_TO_HAND), WX_C(EVENT_EFFECT_TO_ENA), WX_C(EVENT_FACEDOWN_SET), WX_C(EVENT_FACEDOWN_OPENED), WX_C(LOCATION_FACEDOWN), {"LAYER_TRAP", kLayerTrap}, {"LAYER_SEED", kLayerSeed}, {"LAYER_MAGICBOX", kLayerBox}, {"LAYER_FACEDOWN", kLayerFaceDown}, WX_C(EVENT_SOUL_ATTACHED), WX_C(EFFECT_ASSIST_ATTACK), WX_C(EFFECT_NO_ATTACK_NEGATE), WX_C(EVENT_FLIPPED), WX_C(EVENT_UP), WX_C(EVENT_POWER_DOWN), WX_C(EVENT_POWER_ZERO), WX_C(EVENT_TRAP_SET), WX_C(EVENT_ON_PLAY_FIRED), WX_C(EVENT_LIFE_LEFT), WX_C(EFFECT_LOSE_KEYWORD), WX_C(EFFECT_NO_ENA_PAY), WX_C(EFFECT_MULTI_DAMAGE), WX_C(EFFECT_DRAW_PHASE_DOUBLE), WX_C(EFFECT_USE_AS_LDECK), WX_C(EFFECT_GROW_LEVEL_FREE), WX_C(EFFECT_IGNITION_COST_UP), WX_C(EFFECT_DRIVE_ATTACK), WX_C(EFFECT_GAIN_ABILITIES), WX_C(EFFECT_MULTI_KEY), WX_C(EFFECT_SET_BASE_LEVEL), WX_C(EFFECT_SET_BASE_LIMIT), WX_C(EFFECT_NO_GAIN_ABILITY), WX_C(EFFECT_NO_LOSE_ABILITY), WX_C(EFFECT_DAMAGE_SUBSTITUTE), WX_C(REASON_EXCEED), WX_C(EFFECT_CANNOT_GROW), WX_C(EFFECT_INVERT_POWER), WX_C(POWER_INVERT_PLUS), WX_C(POWER_INVERT_MINUS), WX_C(EFFECT_NO_REFRESH_LIFE), WX_C(EFFECT_GUARD_COST), WX_C(GUARD_COST_ENA), WX_C(GUARD_COST_ICON), WX_C(GUARD_COST_TAX), WX_C(GUARD_COST_BY_THREE), WX_C(GUARD_COST_ENA_ALT), WX_C(GUARD_COST_ANY_HAND), WX_C(GUARD_COST_SIGNI_ALT), WX_C(GUARD_COST_LOSE_ABILITY), WX_C(GUARD_COST_SCRIPT), WX_C(EFFECT_COST_RECOLOR), WX_C(EFFECT_NO_COIN_GAIN), WX_C(EFFECT_ABILITY_VETO), WX_C(EFFECT_PAY_AS_ENA), WX_C(EFFECT_ATTACK_DECLARE), WX_C(EFFECT_MUST_TARGET), WX_C(EVENT_FROZEN), WX_C(EFFECT_NO_DAMAGE), WX_C(EFFECT_ZONE_LOCK), WX_C(EFFECT_ADD_PAY_COLOR), WX_C(REASON_LANCER), WX_C(REASON_ATTACK), WX_C(EVENT_DOWN), WX_C(EVENT_GUARDED), WX_C(EVENT_NEGATED), WX_C(EFFECT_SIGNI_LIMIT), WX_C(EFFECT_DRAW_PHASE_COUNT), WX_C(EFFECT_DOUBLE_MINUS), WX_C(EFFECT_NO_REMOVE), WX_C(EFFECT_NO_NEGATE), WX_C(EVENT_BATTLE), WX_C(EFFECT_GROW_COST_ZERO), WX_C(EFFECT_POWER_WATCH), WX_C(EVENT_POWER_REACHED), WX_C(EFFECT_SKIP_PHASE), WX_C(STEP_SIGNI_ATTACK), WX_C(STEP_LRIG_ATTACK), WX_C(RESET_MY_TURN), WX_C(RESET_ATTACK), WX_C(EFFECT_NO_MOVE), WX_C(EFFECT_NO_UP), WX_C(EFFECT_NO_ENCORE_BET), WX_C(EFFECT_NO_PUT_NONHAND), WX_C(EFFECT_GROW_ONLY), WX_C(EFFECT_CRUSH_LIMIT), WX_C(EFFECT_DRAW_LIMIT), WX_C(EVENT_LRIG_ATTACK_STEP), WX_C(REASON_GUARD), WX_C(LOCATION_SEED), WX_C(LOCATION_MAGICBOX), WX_C(LOCATION_UNDER), WX_C(EVENT_BLOOM), WX_C(EVENT_ACCE), WX_C(EFFECT_BANISH_IMMUNE), WX_C(EFFECT_CANNOT_USE), WX_C(EVENT_USE_CARD), WX_C(EVENT_DRIVE), WX_C(EFFECT_CHARM_GUARD), WX_C(EVENT_DRAW_ONE), WX_C(EVENT_OPEN), WX_C(EFFECT_ANY_LEVEL), WX_C(EFFECT_TRIPLE_CRUSH), WX_C(REASON_RESONA), WX_C(REASON_BANISH), WX_C(EFFECT_ATTACK_NEIGHBOR), WX_C(LOCATION_ACCE), WX_C(EFFECT_LANCER), WX_C(EFFECT_S_LANCER), WX_C(EFFECT_DOUBLE_CRUSH), WX_C(EFFECT_ASSASSIN), WX_C(EFFECT_SHOOT), WX_C(EFFECT_GRANT),
    WX_C(EFFECT_CANNOT_ATTACK), WX_C(EFFECT_UPDATE_HAND_LIMIT), WX_C(EFFECT_CANNOT_GUARD), WX_C(EVENT_MOVED_TO_DECK), WX_C(EVENT_VIRUS_REMOVED), WX_C(EVENT_BLOOD_ARMED), WX_C(EVENT_REVEALED_FROM_HAND), WX_C(EFFECT_CANNOT_CRUSH), WX_C(EFFECT_SET_BASE_POWER), WX_C(EVENT_LIFE_ADDED), WX_C(EVENT_LIFEBURST), WX_C(EFFECT_MUST_ATTACK), WX_C(EFFECT_MUST_FRONT), WX_C(EFFECT_FREE_IGNITION), WX_C(EFFECT_RESONA), WX_C(EFFECT_CROSS), WX_C(CROSS_LEFT), WX_C(CROSS_RIGHT), WX_C(EVENT_HEAVEN), WX_C(EFFECT_IMMUNE), WX_C(EFFECT_GUARD_ICON), WX_C(EFFECT_GROW_PROC), WX_C(CRUSH_NON_DAMAGE), WX_C(NOMOVE_BANISH), WX_C(NOMOVE_BOUNCE), WX_C(NOMOVE_SELF_TRASH), WX_C(EFFECT_GRANT_LIFEBURST), WX_C(EFFECT_DISABLE_ABILITY), WX_C(EFFECT_CANNOT_USE_ARTS), WX_C(EFFECT_REDUCE_COST), WX_C(EFFECT_RISE), WX_C(EVENT_RISEN), WX_C(EFFECT_CANNOT_PLAY), WX_C(EFFECT_FLAG_NEXT_USE), WX_C(EFFECT_FLAG_EICHI), WX_C(EFFECT_FLAG_LAYER), WX_C(EFFECT_FLAG_PAY_COLORED), WX_C(EFFECT_PAY_MULTI), WX_C(EFFECT_PAY_COLORED_ONLY), WX_C(EFFECT_COIN_COST_ZERO), WX_C(EFFECT_ACCE_LIMIT), WX_C(EFFECT_ACCE_COST_DOWN), WX_C(EFFECT_NO_ATTACK_DAMAGE), WX_C(EFFECT_ATTACK_COST), WX_C(EFFECT_SET_CLASS), WX_C(EFFECT_ALL_CLASS), WX_C(EFFECT_BANISH_REPLACE), WX_C(EFFECT_MOVE_REDIRECT), WX_C(EFFECT_FLAG_REPLACE_FORCED), WX_C(EFFECT_ADD_TIMING), WX_C(EFFECT_RIDE_TIMING), WX_C(EFFECT_HOLOGRAPH_PEEK), WX_C(EFFECT_FLAG_RESONA_LTRASH), WX_C(EFFECT_FLAG_RULE_TRASH), WX_C(EFFECT_FLAG_LOSE_TIMED), WX_C(EFFECT_ATTACK_DOWN), WX_C(EFFECT_ATTACK_COUNT), WX_C(EFFECT_POWER_CAP), WX_C(EFFECT_ON_PLAY_COST_DOWN), WX_C(EFFECT_ATTACK_BOTH_SIDES), WX_C(EFFECT_LOSE_GAINED), WX_C(EFFECT_EMPTY_ZONE_DAMAGE), WX_C(EFFECT_ATTACH_RETURN), WX_C(EFFECT_FLAG_CROSS_ALL), WX_C(EFFECT_FLAG_COIN_TECH), WX_C(EFFECT_FLAG_NO_NEW), WX_C(EFFECT_FLAG_HAS), WX_C(EFFECT_SEARCH_REVEAL), WX_C(EFFECT_GROW_ANY_TYPE), WX_C(EFFECT_IGNORE_LIMIT_CARD), WX_C(EFFECT_COIN_TECH_TWICE), WX_C(EFFECT_COIN_TECH_COST_DOWN), WX_C(EVENT_ATTACH_RETURNED), WX_C(EVENT_BECAME_DOWN), WX_C(EVENT_BATTLE_END), WX_C(EVENT_ATTACK_END), WX_C(EVENT_DECK_TO_TRASH), WX_C(EVENT_EFFECT_TO_TRASH), WX_C(EVENT_MAGICBOX_OPENED), WX_C(EFFECT_NO_BURST), WX_C(EVENT_ABILITY_FIRED), WX_C(EVENT_TARGETED), WX_C(EVENT_UNDER_LEFT), WX_C(EVENT_ENA_LEFT), WX_C(EVENT_PUT_UNDER), WX_C(LOCATION_SOUL),
    WX_C(ABILITY_AUTO), WX_C(ABILITY_ON_PLAY), WX_C(ABILITY_IGNITION), WX_C(ABILITY_CONTINUOUS), WX_C(ABILITY_LIFEBURST), WX_C(ABILITY_USE),
    WX_C(RESET_PHASE), WX_C(RESET_EVENT), WX_C(RESETS_STANDARD),
    WX_C(PHASE_UP), WX_C(PHASE_DRAW), WX_C(PHASE_ENA), WX_C(PHASE_GROW), WX_C(PHASE_MAIN),
    WX_C(PHASE_ATTACK), WX_C(PHASE_END),
    WX_C(LOCATION_MDECK), WX_C(LOCATION_LIFE), WX_C(LOCATION_LDECK), WX_C(LOCATION_HAND),
    WX_C(LOCATION_TRASH), WX_C(LOCATION_LTRASH), WX_C(LOCATION_ENA), WX_C(LOCATION_CHECK),
    WX_C(LOCATION_EXCLUDE), WX_C(LOCATION_BEAT), WX_C(LOCATION_LRIG_FACEDOWN), WX_C(LOCATION_LRIGZONE), WX_C(LOCATION_LRIG), WX_C(LOCATION_ASSIST), WX_C(LOCATION_KEY),
    WX_C(LOCATION_SIGNI), WX_C(LOCATION_CHEER), WX_C(LOCATION_SZONE), WX_C(LOCATION_FIELD),
    WX_C(TYPE_LRIG), WX_C(TYPE_SIGNI), WX_C(TYPE_ARTS), WX_C(TYPE_SPELL), WX_C(TYPE_ASSIST_LRIG),
    WX_C(TYPE_TOKEN), WX_C(TYPE_PIECE), WX_C(TYPE_KEY), WX_C(TYPE_RESONA), WX_C(TYPE_CRAFT),
    WX_C(TYPE_COIN), WX_C(TYPE_RELAY),
    WX_C(COLOR_WHITE), WX_C(COLOR_RED), WX_C(COLOR_BLUE), WX_C(COLOR_GREEN), WX_C(COLOR_BLACK),
    WX_C(EVENT_ON_PLAY), WX_C(EVENT_LEAVE_FIELD), WX_C(EVENT_BANISHED), WX_C(EVENT_TO_TRASH),
    WX_C(EVENT_TO_ENA), WX_C(EVENT_TO_HAND), WX_C(EVENT_DRAW), WX_C(EVENT_ATTACK), WX_C(EVENT_CRUSHED),
    WX_C(EVENT_DAMAGE), WX_C(EVENT_GROW), WX_C(EVENT_REFRESH), WX_C(EVENT_TURN_END),
    WX_C(EVENT_PHASE_START), WX_C(EVENT_PHASE_END), WX_C(EVENT_CUSTOM),
    WX_C(REASON_RULE), WX_C(REASON_EFFECT), WX_C(REASON_BATTLE), WX_C(REASON_COST),
    WX_C(REASON_DISCARD), WX_C(REASON_DAMAGE),
    WX_C(TIMING_MAIN), WX_C(TIMING_ATTACK), WX_C(TIMING_CUTIN), WX_C(TIMING_PIECE_CUTIN),
};
#undef WX_C

// Duel.LoadScript(name): 오리카 팩의 상수 파일 같은 공용 스크립트. 카드 스크립트 맨 위에서 부른다
int d_LoadScript(lua_State* L) {
  lua_pushboolean(L, D(L).load_named_script(luaL_checkstring(L, 1)));
  return 1;
}

}  // namespace

std::vector<std::pair<const char*, long long>> script_constants() {
  std::vector<std::pair<const char*, long long>> out;
  for (const Const& k : kConstants) out.emplace_back(k.name, static_cast<long long>(k.value));
  return out;
}

void Duel::init_lua() {
  L_ = luaL_newstate();
  *static_cast<Duel**>(lua_getextraspace(L_)) = this;
  open_safe_libs(L_);

  lua_getglobal(L_, "math");
  lua_pushcfunction(L_, l_random);
  lua_setfield(L_, -2, "random");
  lua_pushcfunction(L_, l_randomseed);
  lua_setfield(L_, -2, "randomseed");
  lua_pop(L_, 1);

  lua_newtable(L_);
  lua_setfield(L_, LUA_REGISTRYINDEX, "wx_cards");
  lua_newtable(L_);
  lua_setfield(L_, LUA_REGISTRYINDEX, "wx_effects");

  static const luaL_Reg effect_funcs[] = {
      {"CreateEffect", e_CreateEffect}, {"SetType", e_SetType}, {"SetOwnerPlayer", e_SetOwnerPlayer}, {"SetCode", e_SetCode},
      {"SetProperty", e_SetProperty}, {"SetPayLimit", e_SetPayLimit}, {"GetProperty", e_GetProperty}, {"IsHasProperty", e_IsHasProperty}, {"SetAbilityType", e_SetAbilityType}, {"GetAbilityType", e_GetAbilityType}, {"IsAbilityType", e_IsAbilityType}, {"SetRange", e_SetRange}, {"SetTargetRange", e_SetTargetRange},
      {"SetValue", e_SetValue}, {"SetTarget", e_SetTarget}, {"SetDeclare", e_SetDeclare}, {"SetMinCost", e_SetMinCost}, {"SetCheck", e_SetCheck}, {"SetFlipTo", e_SetFlipTo}, {"SetCondition", e_SetCondition},
      {"SetReset", e_SetReset}, {"SetOperation", e_SetOperation}, {"SetTiming", e_SetTiming}, {"SetEnaCost", e_SetEnaCost}, {"SetCountLimit", e_SetCountLimit},
      {"SetCoinCost", e_SetCoinCost}, {"SetExceedCost", e_SetExceedCost}, {"SetEncore", e_SetEncore}, {"SetEncoreCost", e_SetEncoreCost}, {"SetBet", e_SetBet}, {"SetBetCost", e_SetBetCost},
      {"SetLabelObject", e_SetLabelObject}, {"GetLabelObject", e_GetLabelObject},
      {"SetCost", e_SetCost}, {"SetLabel", e_SetLabel}, {"GetLabel", e_GetLabel},
      {"SetDescription", e_SetDescription}, {"GetDescription", e_GetDescription}, {"GetValue", e_GetValue},
      {"GetHandler", e_GetHandler}, {"GetOwner", e_GetOwner}, {"GetOwnerPlayer", e_GetOwnerPlayer},
      {"GetHandlerPlayer", e_GetHandlerPlayer}, {nullptr, nullptr}};
  static const luaL_Reg card_funcs[] = {
      {"RegisterEffect", c_RegisterEffect}, {"GrantEffect", c_GrantEffect}, {"GetCode", c_GetCode},
      {"GetOriginalCode", c_GetOriginalCode}, {"GetOriginalLevel", c_GetOriginalLevel}, {"GetOriginalPower", c_GetOriginalPower}, {"GetPower", c_GetPower}, {"GetBasePower", c_GetBasePower}, {"GetLevel", c_GetLevel},
      {"GetColor", c_GetColor}, {"IsColor", c_IsColor}, {"IsType", c_IsType}, {"IsSigni", c_IsSigni},
      {"IsClass", c_IsClass}, {"GetLocation", c_GetLocation}, {"IsLocation", c_IsLocation},
      {"GetPreviousLocation", c_GetPreviousLocation}, {"IsPreviousLocation", c_IsPreviousLocation},
      {"GetControler", c_GetControler}, {"GetOwner", c_GetOwner}, {"IsFaceup", c_IsFaceup},
      {"IsDown", c_IsDown}, {"IsUpByEffectThisTurn", c_IsUpByEffectThisTurn}, {"IsUp", c_IsUp}, {"IsFrozen", c_IsFrozen}, {"HasKeyword", c_HasKeyword}, {"HasNoMove", c_HasNoMove},
      {"GetClasses", c_GetClasses}, {"GetLrigTypes", c_GetLrigTypes}, {"IsLrigType", c_IsLrigType},
      {"GetZone", c_GetZone}, {"GetFrontCard", c_GetFrontCard}, {"IsDiscardedThisTurn", c_IsDiscardedThisTurn}, {"GetLimit", c_GetLimit}, {"GetCoinCost", c_GetCoinCost}, {"IsAdjacent", c_IsAdjacent}, {"IsEnteredThisTurn", c_IsEnteredThisTurn}, {"GetCheckOrder", c_GetCheckOrder}, {"GetLayer", c_GetLayer}, {"IsInZone", c_IsInZone}, {"GetPreviousZone", c_GetPreviousZone}, {"HasRiseIcon", c_HasRiseIcon}, {"IsDrive", c_IsDrive}, {"HasAbility", c_HasAbility}, {"GetCrossPartners", c_GetCrossPartners}, {"GetResonaMaterials", c_GetResonaMaterials}, {"HasTiming", c_HasTiming}, {"HasAttacked", c_HasAttacked}, {"HasTrapIcon", c_HasTrapIcon}, {"GetCostTotal", c_GetCostTotal}, {"GetEnaCost", c_GetEnaCost}, {"IsCardName", c_IsCardName}, {"GetCharm", c_GetCharm}, {"IsLevelBetween", c_IsLevelBetween}, {"GetUnderGroup", c_GetUnderGroup}, {"HasAcceIcon", c_HasAcceIcon}, {"IsAcce", c_IsAcce}, {"GetAcceCount", c_GetAcceCount}, {"CanAcce", c_CanAcce}, {"GetAcceGroup", c_GetAcceGroup}, {"IsPreviousAcce", c_IsPreviousAcce}, {"IsPreviousCharm", c_IsPreviousCharm}, {"GetPreviousControler", c_GetPreviousControler}, {"IsPreviousAcceCard", c_IsPreviousAcceCard}, {"IsPuppet", c_IsPuppet}, {"IsLimitCond", c_IsLimitCond}, {"IsSetCard", c_IsSetCard}, {"IsLimitOk", c_IsLimitOk}, {"GetTriggerDescs", c_GetTriggerDescs}, {"GetLayerIndices", c_GetLayerIndices}, {"IsPreviousInfected", c_IsPreviousInfected}, {"IsPreviousCross", c_IsPreviousCross}, {"GetPreviousPower", c_GetPreviousPower}, {"IsPreviousCharmed", c_IsPreviousCharmed}, {"GetFieldID", c_GetFieldID}, {"GetSearchRevealCost", c_GetSearchRevealCost}, {"GetAcceHost", c_GetAcceHost}, {"GetHost", c_GetHost}, {"GetSoul", c_GetSoul}, {"IsAwakened", c_IsAwakened}, {"GetAttachedGroup", c_GetAttachedGroup}, {"CanBeLevel", c_CanBeLevel}, {"GetAnyLevels", c_GetAnyLevels}, {"WasUnder", c_WasUnder}, {"IsLifeBurst", c_IsLifeBurst},
      {"IsCanAttack", c_IsCanAttack}, {"IsRelateToEffect", c_IsRelateToEffect}, {"IsInfected", c_IsInfected},
      {"IsBloodArmed", c_IsBloodArmed}, {"IsSameName", c_IsSameName}, {"IsCross", c_IsCross}, {"HasCrossIcon", c_HasCrossIcon}, {"HasGuardIcon", c_HasGuardIcon}, {"IsTeam", c_IsTeam}, {"IsPreviousUp", c_IsPreviousUp}, {"IsPreviousFrozen", c_IsPreviousFrozen},
      {nullptr, nullptr}};
  static const luaL_Reg duel_funcs[] = {{"RegisterEffect", d_RegisterEffect}, {"Draw", d_Draw},
                                        {"EnaCharge", d_EnaCharge}, {"IsTeam", d_IsTeam}, {"SameTeam", d_SameTeam},
                                        {"SendToTrash", d_SendToTrash}, {"SendToHand", d_SendToHand},
                                        {"SendToEna", d_SendToEna}, {"SendToDeckBottom", d_SendToDeckBottom},
                                        {"Down", d_Down}, {"Freeze", d_Freeze},
                                        {"GetDecktopGroup", d_GetDecktopGroup}, {"LoadScript", d_LoadScript}, {"ConfirmCards", d_ConfirmCards},
                                        {"GetLifetopGroup", d_GetLifetopGroup}, {"SendToLife", d_SendToLife},
                                        {"Crush", d_Crush},
                                        {"SelectCards", d_SelectCards}, {"SelectDiscard", d_SelectDiscard},
                                        {"SelectOption", d_SelectOption}, {"SelectSecretOption", d_SelectSecretOption}, {"PutOnField", d_PutOnField},
                                        {"SetSelectCheck", d_SetSelectCheck},
                                        {"GetCoin", d_GetCoin}, {"GetAttackCount", d_GetAttackCount}, {"EndMainPhase", d_EndMainPhase}, {"AddAttackPhase", d_AddAttackPhase}, {"IsExtraAttackPhase", d_IsExtraAttackPhase}, {"EndAttackPhase", d_EndAttackPhase}, {"SendToCheck", d_SendToCheck}, {"RaiseEvent", d_RaiseEvent}, {"Unride", d_Unride}, {"Grow", d_Grow}, {"SuppressOpponent", d_SuppressOpponent}, {"GetDrawCount", d_GetDrawCount}, {"GetBouncedCount", d_GetBouncedCount}, {"AddCraft", d_AddCraft}, {"LoseGranted", d_LoseGranted}, {"AddCoin", d_AddCoin}, {"GetSubscribers", d_GetSubscribers}, {"GainBarrier", d_GainBarrier}, {"GetBarrier", d_GetBarrier}, {"PlaceLimitUpper", d_PlaceLimitUpper}, {"HasLimitUpper", d_HasLimitUpper}, {"Lose", d_Lose}, {"GainAbilities", d_GainAbilities}, {"GainLayer", d_GainLayer}, {"RemoveZone", d_RemoveZone}, {"RestoreZone", d_RestoreZone}, {"FireTrigger", d_FireTrigger}, {"GetMovedByOpp", d_GetMovedByOpp}, {"GetEnaTrashedByOpp", d_GetEnaTrashedByOpp}, {"GetDeckTrashedCount", d_GetDeckTrashedCount}, {"GetGrowCount", d_GetGrowCount}, {"AddSubscribers", d_AddSubscribers},
                                        {"SendToDeckPosition", d_SendToDeckPosition},
                                        {"SendToDeckShuffle", d_SendToDeckShuffle}, {"RevealCards", d_RevealCards},
                                        {"MoveSigni", d_MoveSigni}, {"ChangeControl", d_ChangeControl}, {"GetPlayerCounter", d_GetPlayerCounter}, {"AddPlayerCounter", d_AddPlayerCounter}, {"Cheer", d_Cheer}, {"BecomeCopy", d_BecomeCopy}, {"Flip", d_Flip}, {"GetAttackZone", d_GetAttackZone}, {"AnnounceNumber", d_AnnounceNumber}, {"AnnounceClass", d_AnnounceClass},
                                        {"SelectOrder", d_SelectOrder}, {"GetDeckMovedCount", d_GetDeckMovedCount},
                                        {"HasGate", d_HasGate}, {"PlaceGate", d_PlaceGate},
                                        {"BloodArm", d_BloodArm}, {"GetSpellsUsedCount", d_GetSpellsUsedCount}, {"GetRefreshCount", d_GetRefreshCount}, {"Damage", d_Damage}, {"GetBanishedCount", d_GetBanishedCount}, {"FireLifeBurst", d_FireLifeBurst}, {"IsExtraTurn", d_IsExtraTurn}, {"GetDownLog", d_GetDownLog}, {"ExtraTurn", d_ExtraTurn}, {"EndTurn", d_EndTurn}, {"UseFree", d_UseFree}, {"UseExceedFree", d_UseExceedFree}, {"GetFieldTrashedCount", d_GetFieldTrashedCount}, {"GetLeftFieldThisPhase", d_GetLeftFieldThisPhase}, {"GetEnaPlacedThisTurn", d_GetEnaPlacedThisTurn}, {"SwapSigni", d_SwapSigni}, {"IsPlayerAffected", d_IsPlayerAffected}, {"GetPaidEna", d_GetPaidEna}, {"GrowByEffect", d_GrowByEffect}, {"CenterGrewThisTurn", d_CenterGrewThisTurn}, {"SetSeed", d_SetSeed}, {"Bloom", d_Bloom}, {"SetLayer", d_SetLayer}, {"GetLayerCard", d_GetLayerCard}, {"OpenLayer", d_OpenLayer}, {"Reface", d_Reface}, {"SetMagicBox", d_SetMagicBox}, {"GetMagicBox", d_GetMagicBox}, {"OpenMagicBox", d_OpenMagicBox}, {"TrashMagicBox", d_TrashMagicBox}, {"GetDeckbottomGroup", d_GetDeckbottomGroup}, {"NegateAttack", d_NegateAttack}, {"PutKey", d_PutKey}, {"Ride", d_Ride}, {"SetTrap", d_SetTrap}, {"OpenTrap", d_OpenTrap}, {"FireTrapIcon", d_FireTrapIcon}, {"GetTrap", d_GetTrap}, {"FireTrapOf", d_FireTrapOf}, {"GetAttacker", d_GetAttacker}, {"Rearrange", d_Rearrange}, {"PayEna", d_PayEna}, {"CanPutAll", d_CanPutAll}, {"CanPutInstead", d_CanPutInstead},
                                        {"GetAttackDrawCount", d_GetAttackDrawCount}, {"GetCutinSpell", d_GetCutinSpell}, {"NegateSpell", d_NegateSpell},
                                        {"AnnounceCard", d_AnnounceCard}, {"GainBond", d_GainBond}, {"GetBonds", d_GetBonds}, {"SelectPile", d_SelectPile}, {"GetLeaveGuards", d_GetLeaveGuards}, {"SelectModes", d_SelectModes}, {"ReplaceBanish", d_ReplaceBanish}, {"LoseAbility", d_LoseAbility}, {"NegateCoinTechs", d_NegateCoinTechs}, {"IsAttackGuarded", d_IsAttackGuarded}, {"ModifyCost", d_ModifyCost}, {"IsAttackDamaged", d_IsAttackDamaged}, {"Charm", d_Charm}, {"AttachFaceDown", d_AttachFaceDown}, {"SetLrigType", d_SetLrigType}, {"GetPhase", d_GetPhase}, {"GetStep", d_GetStep}, {"ShuffleLife", d_ShuffleLife}, {"GetCrushedCount", d_GetCrushedCount}, {"GetCrushLog", d_GetCrushLog}, {"Exclude", d_Exclude}, {"Beat", d_Beat}, {"PutLrigFaceDown", d_PutLrigFaceDown}, {"SkipTurn", d_SkipTurn}, {"Acce", d_Acce}, {"Soul", d_Soul}, {"HasGainedCoin", d_HasGainedCoin}, {"PayCoin", d_PayCoin}, {"HasVirus", d_HasVirus}, {"PlaceVirus", d_PlaceVirus}, {"PlaceHastur", d_PlaceHastur}, {"GetHastur", d_GetHastur}, {"Awaken", d_Awaken}, {"RemoveVirus", d_RemoveVirus},
                                        {"GetSigniZones", d_GetSigniZones}, {"SelectZone", d_SelectZone},
                                        {"GetTurnPlayer", d_GetTurnPlayer}, {"GetTurnCount", d_GetTurnCount}, {"SelectYesNo", d_SelectYesNo},
                                        {"IsBet", d_IsBet}, {"GetBetCount", d_GetBetCount}, {"SetUseCost", d_SetUseCost}, {"GetUseCost", d_GetUseCost}, {"ReduceCost", d_ReduceCost}, {"GetBanisher", d_GetBanisher}, {"GetRiser", d_GetRiser}, {"GetFrontZone", d_GetFrontZone}, {"GetCrusher", d_GetCrusher}, {"GetBattleOpponent", d_GetBattleOpponent}, {"GetArtsUsedCount", d_GetArtsUsedCount}, {"GetPiecesUsedCount", d_GetPiecesUsedCount}, {"GetUsedCards", d_GetUsedCards}, {"SetBurstCost", d_SetBurstCost}, {"GetCoinsPaid", d_GetCoinsPaid}, {"GetRevivedCount", d_GetRevivedCount}, {"GetDiscardedCount", d_GetDiscardedCount}, {"GetDiscardedThisTurn", d_GetDiscardedThisTurn}, {"GetDeckTrashedThisTurn", d_GetDeckTrashedThisTurn}, {"GetOppEffectLifeLeftCount", d_GetOppEffectLifeLeftCount}, {"CanGrow", d_CanGrow}, {"CanGrowAssistToMain", d_CanGrowAssistToMain}, {"GrowAssistToMain", d_GrowAssistToMain}, {"Up", d_Up}, {"PutUnder", d_PutUnder}, {"GetReasonCard", d_GetReasonCard}, {"UseAs", d_UseAs}, {"GetChainPlayer", d_GetChainPlayer}, {"SendToLrigDeck", d_SendToLrigDeck}, {"ReturnLrig", d_ReturnLrig}, {"SendToLrigTrash", d_SendToLrigTrash}, {"CanPayEna", d_CanPayEna},
                                        {"SelectEnaCost", d_SelectEnaCost}, {"PutOnFieldAttacking", d_PutOnFieldAttacking},
                                        {"IsExistingTarget", d_IsExistingTarget},
                                        {"GetMatchingGroup", d_GetMatchingGroup},
                                        {"SelectTarget", d_SelectTarget}, {"SelectTargetGroup", d_SelectTargetGroup}, {"GetFirstTarget", d_GetFirstTarget},
                                        {"GetTargets", d_GetTargets}, {"Banish", d_Banish},
                                        {nullptr, nullptr}};
  set_funcs(L_, "Effect", effect_funcs);
  set_funcs(L_, "Card", card_funcs);
  set_funcs(L_, "Duel", duel_funcs);
  wrap_traced(L_);
  make_meta(L_, kEffectMeta, "Effect");
  make_meta(L_, kCardMeta, "Card");

  lua_register(L_, "GetID", l_GetID);
  if (luaL_dostring(L_, kPrelude) != LUA_OK) {
    log(std::string("prelude 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
  }
  // 유프로처럼 상수(constant.lua: EFFECT_*·LOCATION_*…·SYS_*·RACE_*·LRIG_*·SET_*)와 공용 헬퍼(utility.lua, aux 표)를
  // 카드 스크립트보다 먼저 읽는다. 코어는 상수를 직접 넣지 않는다(값의 원본은 kConstants, 러너가 파일과 맞춰 본다).
  // 파일 이름이 aux가 아닌 건 Windows 예약 장치 이름이라서다
  if (!load_named_script("constant.lua") && cfg_.script) log("constant.lua를 읽지 못함: 스크립트 상수가 없다");
  load_named_script("utility.lua");  // 없으면 건너뛴다(헬퍼를 안 쓰는 케이스)
}

bool Duel::load_named_script(const std::string& name) {
  if (loaded_named_.count(name)) return true;
  // 이름만(폴더 없이) 받는다: script/ 밖을 읽지 못하게
  const bool ok_name = name.size() > 4 && name.compare(name.size() - 4, 4, ".lua") == 0 &&
                       name.find_first_of("/\\:") == std::string::npos && name.find("..") == std::string::npos;
  std::string code;
  if (!ok_name || !cfg_.script || !cfg_.script(name, code)) return false;
  strip_bom(code);
  if (load_text(L_, code, name.c_str()) != LUA_OK || lua_pcall(L_, 0, 0, 0) != LUA_OK) {
    log(name + " 오류: " + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  loaded_named_.insert(name);
  return true;
}

bool Duel::load_script(Cid cid) {
  if (loaded_scripts_.count(cid)) return true;
  const std::string name = "c" + std::to_string(cid) + ".lua";
  std::string code;
  if (!cfg_.script || !cfg_.script(name, code)) return false;  // 스크립트 없음 = 능력 없는 카드
  strip_bom(code);

  lua_newtable(L_);
  lua_pushvalue(L_, -1);
  lua_setglobal(L_, ("c" + std::to_string(cid)).c_str());
  lua_setfield(L_, LUA_REGISTRYINDEX, "wx_cur_table");
  lua_pushinteger(L_, cid);
  lua_setfield(L_, LUA_REGISTRYINDEX, "wx_cur_id");

  if (load_text(L_, code, name.c_str()) != LUA_OK ||
      lua_pcall(L_, 0, 0, 0) != LUA_OK) {
    log(std::string("스크립트 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  loaded_scripts_.insert(cid);
  return true;
}

void Duel::run_initial_effect(CardIdx c, Cid text, EffectId copy_of) {
  if (!load_script(text)) return;
  lua_getglobal(L_, ("c" + std::to_string(text)).c_str());
  lua_getfield(L_, -1, "initial_effect");
  lua_remove(L_, -2);
  if (!lua_isfunction(L_, -1)) {
    lua_pop(L_, 1);
    return;
  }
  const CardIdx saved_card = init_card_;
  const Cid saved_text = init_text_;
  const EffectId saved_copy = init_copy_;
  init_card_ = c;
  init_text_ = text;
  init_copy_ = copy_of;
  push_card(L_, c);
  if (lua_pcall(L_, 1, 0, 0) != LUA_OK) {
    log(std::string("initial_effect 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
  }
  init_card_ = saved_card;
  init_text_ = saved_text;
  init_copy_ = saved_copy;
}

bool Duel::call_filter(int ref, EffectId e, CardIdx c) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  push_card(L_, c);
  if (lua_pcall(L_, 2, 1, 0) != LUA_OK) {
    log(std::string("대상 필터 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  bool r = lua_toboolean(L_, -1);
  lua_pop(L_, 1);
  return r;
}

bool Duel::call_condition(int ref, EffectId e) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  if (lua_pcall(L_, 1, 1, 0) != LUA_OK) {
    log(std::string("조건 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  bool r = lua_toboolean(L_, -1);
  lua_pop(L_, 1);
  return r;
}

std::string Duel::call_cost(int ref, EffectId e, PlayerId p, const std::string& base) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  lua_pushinteger(L_, p);
  lua_pushstring(L_, base.c_str());
  if (lua_pcall(L_, 3, 1, 0) != LUA_OK || lua_type(L_, -1) != LUA_TSTRING) {
    log(std::string("코스트 함수 오류: ") + (lua_isstring(L_, -1) ? lua_tostring(L_, -1) : "문자열이 아님"));
    lua_pop(L_, 1);
    return "";
  }
  std::string r = lua_tostring(L_, -1);
  lua_pop(L_, 1);
  return r;
}

int32_t Duel::call_value(int ref, EffectId e, CardIdx c) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  push_card(L_, c);
  if (lua_pcall(L_, 2, 1, 0) != LUA_OK) {
    log(std::string("값 함수 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return 0;
  }
  int32_t r = static_cast<int32_t>(lua_tointeger(L_, -1));
  lua_pop(L_, 1);
  return r;
}

namespace {
void push_group(lua_State* L, const std::vector<CardIdx>& cards) {
  lua_createtable(L, static_cast<int>(cards.size()), 0);
  for (size_t i = 0; i < cards.size(); ++i) {
    push_card(L, cards[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  lua_getglobal(L, "Group");
  lua_setmetatable(L, -2);
}

// e, tp, eg, ep, ev, re, r, rp
int push_trigger_args(lua_State* L, const Pending& t) {
  push_effect(L, t.effect);
  lua_pushinteger(L, t.player);
  push_group(L, t.event.cards);
  lua_pushinteger(L, t.event.player);
  lua_pushinteger(L, t.event.value);
  push_effect(L, t.event.reason_effect);
  lua_pushinteger(L, t.event.reason);
  lua_pushinteger(L, t.event.reason_player);
  return 8;
}
}  // namespace

bool Duel::call_immune(int ref, EffectId e, CardIdx src, PlayerId p, bool burst) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  push_card(L_, src);
  lua_pushinteger(L_, p);
  lua_pushboolean(L_, burst);
  if (lua_pcall(L_, 4, 1, 0) != LUA_OK) {
    log(std::string("면역 함수 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  const bool r = lua_toboolean(L_, -1);
  lua_pop(L_, 1);
  return r;
}

bool Duel::call_no_move(int ref, EffectId e, CardIdx c, uint32_t to_loc, uint32_t reason, PlayerId rp) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  push_card(L_, c);
  lua_pushinteger(L_, to_loc);
  lua_pushinteger(L_, reason);
  lua_pushinteger(L_, rp);
  if (lua_pcall(L_, 5, 1, 0) != LUA_OK) {
    log(std::string("이동 금지 함수 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  const bool r = lua_toboolean(L_, -1);
  lua_pop(L_, 1);
  return r;
}

bool Duel::call_damage_filter(int ref, EffectId e, CardIdx src, PlayerId by, bool attack, PlayerId p) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  push_card(L_, src);
  lua_pushinteger(L_, by);
  lua_pushboolean(L_, attack);
  lua_pushinteger(L_, p);
  if (lua_pcall(L_, 5, 1, 0) != LUA_OK) {
    log(std::string("데미지 필터 함수 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  const bool r = lua_toboolean(L_, -1);
  lua_pop(L_, 1);
  return r;
}

std::pair<uint32_t, bool> Duel::call_redirect(int ref, EffectId e, CardIdx c, uint32_t from_loc, uint32_t to_loc, uint32_t reason, PlayerId rp) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_effect(L_, e);
  push_card(L_, c);
  lua_pushinteger(L_, from_loc);
  lua_pushinteger(L_, to_loc);
  lua_pushinteger(L_, reason);
  lua_pushinteger(L_, rp);
  if (lua_pcall(L_, 6, 2, 0) != LUA_OK) {
    log(std::string("이동 대체 함수 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return {0, false};
  }
  const auto loc = static_cast<uint32_t>(lua_isinteger(L_, -2) ? lua_tointeger(L_, -2) : 0);
  const bool bottom = lua_toboolean(L_, -1);
  lua_pop(L_, 2);
  return {loc, bottom};
}

bool Duel::call_group_check(int ref, const std::vector<CardIdx>& g) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  push_group(L_, g);
  if (lua_pcall(L_, 1, 1, 0) != LUA_OK) {
    log(std::string("조합 검증 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  const bool r = lua_toboolean(L_, -1);
  lua_pop(L_, 1);
  return r;
}

// 트리거 조건, 또는 대상 함수의 chk==0 확인. 선택 요청(yield)은 할 수 없다.
bool Duel::call_trigger_check(int ref, const Pending& t, bool is_target) {
  lua_rawgeti(L_, LUA_REGISTRYINDEX, ref);
  int n = push_trigger_args(L_, t);
  if (is_target) {
    lua_pushinteger(L_, 0);
    ++n;
  }
  if (lua_pcall(L_, n, 1, 0) != LUA_OK) {
    log(std::string(is_target ? "대상 확인 오류: " : "트리거 조건 오류: ") + lua_tostring(L_, -1));
    lua_pop(L_, 1);
    return false;
  }
  bool r = lua_toboolean(L_, -1);
  lua_pop(L_, 1);
  return r;
}

// Lua 함수를 코루틴으로 돌린다. 스크립트가 선택을 요청하면(yield) 엔진 코루틴도 같이 멈췄다가
// 응답을 받아 이어 간다. 확정 전 선택이 취소되면 Canceled가 이 함수 밖으로 나가고 코루틴은 버린다.
Task<> Duel::run_lua(int fn_ref, const Pending& t, bool chk) {
  struct ThreadRef {
    lua_State* L;
    int ref;
    ~ThreadRef() { luaL_unref(L, LUA_REGISTRYINDEX, ref); }
  };
  const Effect& e = *effects.get(t.effect);
  lua_State* T = lua_newthread(L_);
  ThreadRef keep{L_, luaL_ref(L_, LUA_REGISTRYINDEX)};
  int nargs = 0;
  if (fn_ref == 0) {
    lua_getglobal(T, "__wx_resolve");
    if (e.declare_ref) lua_rawgeti(T, LUA_REGISTRYINDEX, e.declare_ref); else lua_pushnil(T);
    if (e.target_ref) lua_rawgeti(T, LUA_REGISTRYINDEX, e.target_ref); else lua_pushnil(T);
    if (e.operation_ref) lua_rawgeti(T, LUA_REGISTRYINDEX, e.operation_ref); else lua_pushnil(T);
    nargs = 3;
  } else {
    lua_rawgeti(T, LUA_REGISTRYINDEX, fn_ref);
  }
  nargs += push_trigger_args(T, t);
  if (chk) {
    lua_pushinteger(T, 1);
    ++nargs;
  }
  for (;;) {
    int nres = 0;
    const int st = lua_resume(T, L_, nargs, &nres);
    if (st == LUA_YIELD && lua_task) {
      lua_pop(T, nres);
      auto task = std::move(lua_task);
      lua_task = nullptr;
      const bool ok = co_await task();
      lua_pushboolean(T, ok);
      nargs = 1;
      continue;
    }
    if (st == LUA_YIELD) {
      lua_pop(T, nres);
      if (!lua_request) {
        log("선택 요청 없이 yield함");
        break;
      }
      Request req = std::move(*lua_request);
      lua_request.reset();
      auto reply = std::move(lua_reply);
      lua_reply = nullptr;
      Response res = co_await ask(std::move(req));
      nargs = reply ? reply(T, res) : 0;
      continue;
    }
    if (st != LUA_OK) {
      log(std::string("효과 처리 오류: ") + (lua_tostring(T, -1) ? lua_tostring(T, -1) : "?"));
      unref(select_check_ref);  // 걸어 둔 선택 검증이 다음 선택으로 새지 않게
    }
    break;
  }
}

void Duel::unref(int& ref) {
  if (ref && L_) luaL_unref(L_, LUA_REGISTRYINDEX, ref);
  ref = 0;
}

}  // namespace wx
