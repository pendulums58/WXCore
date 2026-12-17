// script/constant.lua(유프로 constant.lua)가 코어 상수·classes 표와 맞는지. 코어는 상수를 직접 넣지 않고 이 파일을 읽는다
#include <lauxlib.h>
#include <lua.h>
#include <lualib.h>

#include <algorithm>
#include <cctype>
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

// 실행해 봐야 드러나는 오타(없는 aux 함수·상수는 nil이 되어 효과 처리 중에 멈춘다)를 글자만 보고 찾는다
TEST_CASE("카드 스크립트: 없는 aux 함수·상수를 쓰지 않는다", "사용자 제보 2026-12-16: WXEX1-63의 aux.SearchDeck") {
  std::string constants, utility;
  CHECK(wxtest::read_script_file("constant.lua", constants) && wxtest::read_script_file("utility.lua", utility));
  auto word = [](char c) { return c == '_' || std::isalnum(static_cast<unsigned char>(c)); };
  // 주석과 문자열을 뺀 낱말마다 f(낱말, 앞의 수식, 뒤에 =가 오는가). 수식은 「aux.」처럼 점·콜론까지
  auto scan = [&](const std::string& s, auto&& f) {
    std::string prefix;
    for (size_t i = 0; i < s.size();) {
      if (s.compare(i, 4, "--[[") == 0) {
        i = std::min(s.find("]]", i), s.size() - 2) + 2;
      } else if (s.compare(i, 2, "--") == 0) {
        i = std::min(s.find('\n', i), s.size());
      } else if (s[i] == '"' || s[i] == '\'') {
        const char q = s[i++];
        while (i < s.size() && s[i] != q) i += s[i] == '\\' ? 2 : 1;
        ++i;
        prefix.clear();
      } else if (word(s[i])) {
        const size_t b = i;
        while (i < s.size() && word(s[i])) ++i;
        const std::string w = s.substr(b, i - b);
        size_t n = i;
        while (n < s.size() && s[n] == ' ') ++n;
        f(w, prefix, n + 1 < s.size() && s[n] == '=' && s[n + 1] != '=');
        prefix = i < s.size() && (s[i] == '.' || s[i] == ':') ? w + s[i++] : std::string();
      } else {
        prefix = (s[i] == '.' || s[i] == ':') ? std::string(1, s[i]) : std::string();
        ++i;
      }
    }
  };
  auto upper = [](const std::string& w) {  // EVENT_ATTACK 꼴
    return std::isupper(static_cast<unsigned char>(w[0])) && w.find('_') != std::string::npos &&
           std::none_of(w.begin(), w.end(), [](unsigned char c) { return std::islower(c); });
  };
  std::set<std::string> known, aux;
  for (const auto& [name, value] : load_constants(constants)) known.insert(name);
  std::string last;
  scan(utility, [&](const std::string& w, const std::string& pre, bool assign) {
    if (pre == "aux." && (assign || last == "aux")) aux.insert(w);
    last = w == "function" ? "fn" : (last == "fn" && w == "aux") ? "aux" : std::string();
  });
  CHECK(aux.size() > 50 && known.size() > 300);
  int files = 0;
  for (const wx::Cid cid : wxtest::Fixture::db().all_cids()) {
    std::string code;
    if (!wxtest::Fixture::db().read_script("c" + std::to_string(cid) + ".lua", code)) continue;
    ++files;
    // 둘 중 하나를 고르는 것은 이름이 적힌 선택지로(SelectOption + aux.STR). 예/아니오로 물으면 어느 쪽이 「예」인지 안 보인다
    for (size_t i = code.find("SelectYesNo("); i != std::string::npos; i = code.find("SelectYesNo(", i + 1)) {
      const std::string line = code.substr(i, code.find('\n', i) - i);
      const size_t then = line.find(") then Duel."), other = line.find(" else Duel.");
      const bool bad = then != std::string::npos && then < 20 && other != std::string::npos;
      if (bad) std::printf("    c%u.lua: 예/아니오로 둘 중 하나를 고른다: %s\n", static_cast<unsigned>(cid), line.c_str());
      CHECK(!bad);
    }
    // 선택지 글이 DB에 있고, 번호(①②)만 남은 빈 글이 아니다
    for (size_t i = code.find("Duel.SelectOption("); i != std::string::npos; i = code.find("Duel.SelectOption(", i + 1)) {
      const std::string line = code.substr(i, code.find('\n', i) - i);
      if (code.find("local function lb_choice") != std::string::npos) break;  // 안 쓰는 도우미가 남은 카드(4217~4273)
      for (size_t j = line.find("aux.Stringid(id,"); j != std::string::npos; j = line.find("aux.Stringid(id,", j + 1)) {
        const size_t n = j + 16;
        if (!std::isdigit(static_cast<unsigned char>(line[n]))) continue;
        const std::string text = wxtest::Fixture::db().desc_text(static_cast<uint32_t>(cid) * 32 + static_cast<uint32_t>(std::atoi(line.c_str() + n)));
        const bool bad = text.empty() || text == "①" || text == "②" || text == "③";
        if (bad) std::printf("    c%u.lua: 글 없는 선택지 %s\n", static_cast<unsigned>(cid), line.substr(j, 20).c_str());
        CHECK(!bad);
      }
    }
    // 코어가 내는 페이즈 이벤트만 듣는다(「ターン終了時」는 EVENT_TURN_END). 나머지는 영영 발동하지 않는다
    for (const auto& [ev, phases] : {std::pair<std::string, std::string>{"EVENT_PHASE_START+PHASE_", " UP ENA GROW MAIN ATTACK "}, {"EVENT_PHASE_END+PHASE_", " ATTACK "}})
      for (size_t i = code.find(ev); i != std::string::npos; i = code.find(ev, i)) {
        const size_t b = i += ev.size();
        while (i < code.size() && word(code[i])) ++i;
        const bool bad = phases.find(" " + code.substr(b, i - b) + " ") == std::string::npos;
        if (bad) std::printf("    c%u.lua: 코어가 내지 않는 이벤트 %s%s\n", static_cast<unsigned>(cid), ev.c_str(), code.substr(b, i - b).c_str());
        CHECK(!bad);
      }
    std::set<std::string> own;
    scan(code, [&](const std::string& w, const std::string&, bool assign) {
      if (assign) own.insert(w);
    });
    scan(code, [&](const std::string& w, const std::string& pre, bool) {
      const bool bad = pre == "aux." ? !aux.count(w) && !own.count(w) : pre.empty() && upper(w) && !known.count(w) && !own.count(w);
      if (bad) std::printf("    c%u.lua: 없는 이름 %s%s\n", static_cast<unsigned>(cid), pre.c_str(), w.c_str());
      CHECK(!bad);
    });
  }
  CHECK(files > 6000);
}
