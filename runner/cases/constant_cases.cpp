// script/constant.lua(유프로 constant.lua)가 코어 상수·classes 표와 맞는지. 코어는 상수를 직접 넣지 않고 이 파일을 읽는다
#include <lauxlib.h>
#include <lua.h>
#include <lualib.h>

#include <cstdio>
#include <map>
#include <set>
#include <string>

#include "constants.h"
#include "duel.h"
#include "fixture.h"
#include "test.h"

namespace {

// constant.lua를 새 Lua에서 돌려 전역 정수를 모은다
std::map<std::string, long long> load_constants(const std::string& code) {
  std::map<std::string, long long> out;
  lua_State* L = luaL_newstate();
  if (luaL_loadbuffer(L, code.data(), code.size(), "@constant.lua") == LUA_OK && lua_pcall(L, 0, 0, 0) == LUA_OK) {
    lua_pushglobaltable(L);
    lua_pushnil(L);
    while (lua_next(L, -2)) {
      if (lua_type(L, -2) == LUA_TSTRING && lua_isinteger(L, -1)) out[lua_tostring(L, -2)] = lua_tointeger(L, -1);
      lua_pop(L, 1);
    }
  }
  lua_close(L);
  return out;
}

}  // namespace

TEST_CASE("constant.lua: 엔진 블록은 코어 상수 그대로(wx_runner --write-constants)", "결정 2026-12-11: 유프로식 constant.lua") {
  std::string code;
  CHECK(wxtest::read_script_file("constant.lua", code));
  CHECK(code.find(wxtest::engine_constants_block()) != std::string::npos);
  const auto got = load_constants(code);
  for (const auto& [name, value] : wx::script_constants()) {
    auto it = got.find(name);
    CHECK(it != got.end() && it->second == value);
  }
}

TEST_CASE("constant.lua 클래스 블록과 lang/ja/strings.conf 이름이 하나씩 맞는다(SYS_·RACE_·LRIG_·SET_, build_db.py)", "결정 2026-12-11: 유프로식 constant.lua·strings.conf") {
  std::string code;
  CHECK(wxtest::read_script_file("constant.lua", code));
  const auto got = load_constants(code);
  static const char* kPrefix[] = {"SYS_", "RACE_", "LRIG_", "SET_"};
  std::set<std::pair<int, long long>> named, constant;
  for (const auto& [kind, id] : wxtest::Fixture::db().class_keys())
    if (id < 1000 || kind == 3) named.insert({kind, id});  // 공식만(오리카는 팩의 <팩>_constant.lua·strings.conf)
  for (const auto& [name, value] : got)
    for (int kind = 0; kind < 4; ++kind)
      if (name.rfind(kPrefix[kind], 0) == 0) constant.insert({kind, value});
  for (const auto& k : named)
    if (!constant.count(k)) std::printf("    상수 없는 이름: kind %d ID %lld\n", k.first, k.second);
  for (const auto& k : constant)
    if (!named.count(k)) std::printf("    이름 없는 상수: kind %d ID %lld\n", k.first, k.second);
  CHECK(named == constant && named.size() > 150);
  CHECK(wxtest::Fixture::db().warnings().empty());
  CHECK(wxtest::Fixture::db().class_name(wx::class_code(3, 0)) == "정상");
  CHECK(wxtest::Fixture::db().class_name(wx::class_code(3, 0), true) == "精像");
}

TEST_CASE("Duel.LoadScript: script/의 공용 파일을 대전마다 한 번 읽는다. 폴더가 든 이름은 거부", "결정 2026-12-11: 오리카 상수는 스크립트가 LoadScript로") {
  wxtest::Fixture f;
  f.scripts["orica_constant.lua"] = "ORICA_LOADS = (ORICA_LOADS or 0) + 1\nRACE_ORICA = 1000\n";
  f.scripts["c900.lua"] =
      "Duel.LoadScript(\"orica_constant.lua\")\n"
      "local s,id=GetID()\n"
      "function s.initial_effect(c) end\n";
  f.start();
  auto& d = f.d();
  CHECK(d.load_named_script("orica_constant.lua"));
  CHECK(d.load_named_script("orica_constant.lua"));
  CHECK(!d.load_named_script("../orica_constant.lua"));
  CHECK(!d.load_named_script("missing_constant.lua"));
  lua_State* L = d.lua();
  lua_getglobal(L, "ORICA_LOADS");
  CHECK(lua_tointeger(L, -1) == 1);
  lua_getglobal(L, "RACE_ORICA");
  CHECK(lua_tointeger(L, -1) == 1000);
  lua_getglobal(L, "EFFECT_TYPE_SINGLE");
  CHECK(lua_isinteger(L, -1));
  lua_pop(L, 3);
}
