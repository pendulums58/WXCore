#include "ai_executor.h"

#include <algorithm>

#include "lua_sandbox.h"
#include "wx_api.h"

namespace wxai_impl {

namespace {

// on_request 동안의 문맥(레지스트리의 light userdata)
struct Ctx {
  const wxframe::FieldModel* f;
  const Request* r;
  uint8_t me;
  const Weights* w;
  ExecResult* out;
  const CardLookup* lookup;
};

const char kCtxKey = 0;

Ctx& ctx(lua_State* L) {
  lua_rawgetp(L, LUA_REGISTRYINDEX, &kCtxKey);
  Ctx* c = static_cast<Ctx*>(lua_touserdata(L, -1));
  lua_pop(L, 1);
  if (!c) luaL_error(L, "executor: on_request 밖에서 부름");
  return *c;
}

// 플레이어 인자(ME·OPP는 AI 기준 0·1) → 실제 플레이어 번호
uint8_t player_arg(lua_State* L, int i) {
  const int p = static_cast<int>(luaL_checkinteger(L, i));
  return static_cast<uint8_t>((ctx(L).me + p) & 1);
}

std::vector<uint32_t> zone_cards(const Ctx& c, uint8_t owner, const char* name) {
  for (const auto& z : c.f->zones())
    if (z.owner == owner && z.name == name) return c.f->zone(z.id);
  return {};
}

uint32_t cid_of(const Ctx& c, uint32_t handle) {
  const wx_card_info* i = handle ? c.f->card(handle) : nullptr;
  return i ? i->cid : 0;
}

double param_of(const Ctx& c, const char* name, double def) { return c.w->get(std::string("x.") + name, def); }

int s_turn(lua_State* L) {
  lua_pushinteger(L, ctx(L).f->game().turn_count);
  return 1;
}
int s_my_turn(lua_State* L) {
  const Ctx& c = ctx(L);
  lua_pushboolean(L, c.f->game().turn_player == c.me);
  return 1;
}
int s_phase(lua_State* L) {
  lua_pushinteger(L, ctx(L).f->game().phase);
  return 1;
}
int s_coins(lua_State* L) {
  const uint8_t p = player_arg(L, 2);
  lua_pushinteger(L, ctx(L).f->player(p).coins);
  return 1;
}
// 센터 루리그 레벨(맨 위 카드)
int s_level(lua_State* L) {
  const Ctx& c = ctx(L);
  const auto cards = zone_cards(c, player_arg(L, 2), "lrig_center");
  const wx_card_info* i = cards.empty() ? nullptr : c.f->card(cards.back());
  lua_pushinteger(L, i ? i->level : 0);
  return 1;
}
int s_count(lua_State* L) {
  const Ctx& c = ctx(L);
  lua_pushinteger(L, static_cast<lua_Integer>(zone_cards(c, player_arg(L, 2), luaL_checkstring(L, 3)).size()));
  return 1;
}
int s_life(lua_State* L) {
  const Ctx& c = ctx(L);
  lua_pushinteger(L, static_cast<lua_Integer>(zone_cards(c, player_arg(L, 2), "life_cloth").size()));
  return 1;
}
// 그 존의 cid 목록(모르는 카드는 0)
int s_cids(lua_State* L) {
  const Ctx& c = ctx(L);
  const auto cards = zone_cards(c, player_arg(L, 2), luaL_checkstring(L, 3));
  lua_createtable(L, static_cast<int>(cards.size()), 0);
  for (size_t i = 0; i < cards.size(); ++i) {
    lua_pushinteger(L, cid_of(c, cards[i]));
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  return 1;
}
int s_has(lua_State* L) {
  const Ctx& c = ctx(L);
  const auto cards = zone_cards(c, player_arg(L, 2), luaL_checkstring(L, 3));
  const uint32_t want = static_cast<uint32_t>(luaL_checkinteger(L, 4));
  lua_pushboolean(L, std::any_of(cards.begin(), cards.end(), [&](uint32_t h) { return cid_of(c, h) == want; }));
  return 1;
}
// s:option(kind, cid) — 행동 요청에서 그 종류·카드의 선택지 번호(1부터). 카드 요청이면 kind는 무시. 없으면 nil
int s_option(lua_State* L) {
  const Ctx& c = ctx(L);
  const int kind = static_cast<int>(luaL_checkinteger(L, 2));
  const uint32_t want = static_cast<uint32_t>(luaL_checkinteger(L, 3));
  for (size_t i = 0; i < c.r->options.size(); ++i) {
    const Option& o = c.r->options[i];
    if (c.r->type == WX_REQ_SELECT_ACTION && o.kind != kind) continue;
    if (cid_of(c, o.handle) == want) {
      lua_pushinteger(L, static_cast<lua_Integer>(i + 1));
      return 1;
    }
  }
  lua_pushnil(L);
  return 1;
}
// s:prefer(i, 규칙 이름, 기본 가산점) — 학습 파일에 x.<이름>이 있으면 그 값
int s_prefer(lua_State* L) {
  Ctx& c = ctx(L);
  const lua_Integer i = luaL_checkinteger(L, 2);
  const char* rule = luaL_checkstring(L, 3);
  const double def = luaL_checknumber(L, 4);
  const size_t n = c.r->type == WX_REQ_YES_NO ? 2 : c.r->options.size();
  if (i >= 1 && static_cast<size_t>(i) <= n)
    c.out->bonus[static_cast<size_t>(i - 1)] += param_of(c, rule, def);
  return 0;
}
// s:answer(i, ...) — 점수로 나타낼 수 없는 선택만 직접 답한다
int s_answer(lua_State* L) {
  Ctx& c = ctx(L);
  c.out->direct.clear();
  for (int k = 2; k <= lua_gettop(L); ++k) c.out->direct.push_back(static_cast<size_t>(luaL_checkinteger(L, k) - 1));
  c.out->has_direct = true;
  return 0;
}
// s:card(cid) — 인쇄 값 {level, power, color, type, guard}. 모르는 카드면 nil
int s_card(lua_State* L) {
  const Ctx& c = ctx(L);
  const uint32_t cid = static_cast<uint32_t>(luaL_checkinteger(L, 2));
  const ExecCard k = cid && *c.lookup ? (*c.lookup)(cid) : ExecCard{};
  if (!k.known) {
    lua_pushnil(L);
    return 1;
  }
  lua_createtable(L, 0, 5);
  lua_pushinteger(L, k.level);
  lua_setfield(L, -2, "level");
  lua_pushinteger(L, k.power);
  lua_setfield(L, -2, "power");
  lua_pushinteger(L, k.color);
  lua_setfield(L, -2, "color");
  lua_pushinteger(L, k.type);
  lua_setfield(L, -2, "type");
  lua_pushboolean(L, k.guard);
  lua_setfield(L, -2, "guard");
  return 1;
}
// param(이름, 기본값) — 문턱값. 학습 파일에 x.<이름>이 있으면 그 값
int g_param(lua_State* L) {
  lua_pushnumber(L, param_of(ctx(L), luaL_checkstring(L, 1), luaL_checknumber(L, 2)));
  return 1;
}

void set_int(lua_State* L, const char* name, lua_Integer v) {
  lua_pushinteger(L, v);
  lua_setglobal(L, name);
}

}  // namespace

Executor::~Executor() {
  if (L_) lua_close(L_);
}

bool Executor::load(const std::string& code, const std::string& name, std::string& error) {
  if (L_) lua_close(L_);
  L_ = luaL_newstate();
  name_ = name;
  wx::open_safe_libs(L_);
  // 결정론: 난수는 쓰지 않는다(AI 난수는 AI 전용 PRNG)
  lua_getglobal(L_, LUA_MATHLIBNAME);
  lua_pushnil(L_);
  lua_setfield(L_, -2, "random");
  lua_pushnil(L_);
  lua_setfield(L_, -2, "randomseed");
  lua_pop(L_, 1);
  set_int(L_, "ME", 0);
  set_int(L_, "OPP", 1);
  static const std::pair<const char*, int> kConsts[] = {
      {"REQ_YES_NO", WX_REQ_YES_NO},       {"REQ_CARDS", WX_REQ_SELECT_CARDS}, {"REQ_OPTION", WX_REQ_SELECT_OPTION},
      {"REQ_ACTION", WX_REQ_SELECT_ACTION}, {"ACT_END", WX_ACT_END},          {"ACT_PLAY", WX_ACT_PLAY_SIGNI},
      {"ACT_REMOVE", WX_ACT_REMOVE},       {"ACT_USE", WX_ACT_USE},            {"ACT_ABILITY", WX_ACT_ABILITY},
      {"ACT_GROW", WX_ACT_GROW},           {"ACT_KEY", WX_ACT_KEY},            {"ACT_RESONA", WX_ACT_RESONA},
      {"HINT_MULLIGAN", WX_HINT_MULLIGAN}, {"HINT_ENA_CHARGE", WX_HINT_ENA_CHARGE}, {"HINT_GROW", WX_HINT_GROW},
      {"HINT_PAY_ENA", WX_HINT_PAY_ENA},   {"HINT_MAIN", WX_HINT_MAIN},        {"HINT_ATTACK_SIGNI", WX_HINT_ATTACK_SIGNI},
      {"HINT_ATTACK_LRIG", WX_HINT_ATTACK_LRIG}, {"HINT_GUARD", WX_HINT_GUARD}, {"HINT_DISCARD", WX_HINT_DISCARD},
      {"HINT_USE_TRIGGER", WX_HINT_USE_TRIGGER}, {"HINT_LIFEBURST", WX_HINT_LIFEBURST}, {"HINT_SCRIPT", WX_HINT_SCRIPT},
      {"HINT_PRE_ATTACK", WX_HINT_PRE_ATTACK}, {"HINT_DEFENSE", WX_HINT_DEFENSE}, {"HINT_TARGET", WX_HINT_TARGET},
      {"HINT_MODE", WX_HINT_MODE},         {"HINT_SELECT", WX_HINT_SELECT},     {"HINT_BET", WX_HINT_BET},
      {"HINT_DECLARE", WX_HINT_DECLARE},   {"HINT_ZONE", WX_HINT_ZONE},         {"HINT_EXCEED", WX_HINT_EXCEED},
      {"PHASE_MAIN", WX_PHASE_MAIN},       {"PHASE_ATTACK", WX_PHASE_ATTACK},   {"PHASE_GROW", WX_PHASE_GROW}};
  for (const auto& [n, v] : kConsts) set_int(L_, n, v);
  lua_pushcfunction(L_, g_param);
  lua_setglobal(L_, "param");
  if (wx::load_text(L_, code, name.c_str()) != LUA_OK || lua_pcall(L_, 0, 0, 0) != LUA_OK) {
    error = lua_tostring(L_, -1) ? lua_tostring(L_, -1) : "executor 로드 오류";
    lua_close(L_);
    L_ = nullptr;
    return false;
  }
  return true;
}

ExecResult Executor::on_request(const wxframe::FieldModel& f, const Request& r, uint8_t me, const Weights& w) {
  ExecResult out;
  if (!L_) return out;
  lua_getglobal(L_, "on_request");
  if (!lua_isfunction(L_, -1)) {
    lua_pop(L_, 1);
    return out;
  }
  Ctx c{&f, &r, me, &w, &out, &lookup_};
  lua_pushlightuserdata(L_, &c);
  lua_rawsetp(L_, LUA_REGISTRYINDEX, &kCtxKey);
  // r
  lua_createtable(L_, 0, 6);
  auto field = [&](const char* k, lua_Integer v) {
    lua_pushinteger(L_, v);
    lua_setfield(L_, -2, k);
  };
  field("hint", r.hint);
  field("type", r.type);
  field("min", r.min);
  field("max", r.max);
  field("source", cid_of(c, r.source));
  // 예/아니오는 선택지 1 = 아니오(0), 2 = 예(1)
  std::vector<Option> opts = r.options;
  if (r.type == WX_REQ_YES_NO) {
    opts.assign(2, Option{});
    opts[1].value = 1;
  }
  lua_createtable(L_, static_cast<int>(opts.size()), 0);
  for (size_t i = 0; i < opts.size(); ++i) {
    const Option& o = opts[i];
    lua_createtable(L_, 0, 5);
    field("kind", o.kind);
    field("cid", cid_of(c, o.handle));
    field("value", o.value);
    field("zone", o.zone);
    const wx_card_info* ci = o.handle ? f.card(o.handle) : nullptr;
    lua_pushboolean(L_, ci && (ci->flags & 1));
    lua_setfield(L_, -2, "down");  // 그 카드가 다운 상태
    lua_rawseti(L_, -2, static_cast<lua_Integer>(i + 1));
  }
  lua_setfield(L_, -2, "options");
  // s
  static const luaL_Reg kState[] = {{"turn", s_turn},     {"my_turn", s_my_turn}, {"phase", s_phase},   {"coins", s_coins},
                                    {"level", s_level},   {"count", s_count},     {"life", s_life},     {"cids", s_cids},
                                    {"has", s_has},       {"option", s_option},   {"prefer", s_prefer}, {"answer", s_answer},
                                    {"card", s_card},
                                    {nullptr, nullptr}};
  luaL_newlib(L_, kState);
  error_.clear();
  if (lua_pcall(L_, 2, 0, 0) != LUA_OK) {
    error_ = name_ + ": " + (lua_tostring(L_, -1) ? lua_tostring(L_, -1) : "?");
    lua_pop(L_, 1);
    out = ExecResult{};
  }
  lua_pushnil(L_);
  lua_rawsetp(L_, LUA_REGISTRYINDEX, &kCtxKey);
  return out;
}

}  // namespace wxai_impl
