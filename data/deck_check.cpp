#include "deck_check.h"

#include <lauxlib.h>
#include <lua.h>
#include <lualib.h>

#include <algorithm>
#include <cctype>
#include <filesystem>
#include <fstream>
#include <sstream>

#include "json.h"
#include "lua_sandbox.h"

namespace wxtest {

namespace {

CardDb* g_db = nullptr;  // 검사 하나 동안만(Lua 함수에서 쓴다)

// Deck.NameHasFormat(name_key, bits): 같은 이름(카드 표의 name_key)에 bits 포맷 아이콘이 붙은 인쇄본이 있는가
int l_name_has_format(lua_State* L) {
  lua_pushboolean(L, g_db->name_has_format(static_cast<wx::Cid>(luaL_checkinteger(L, 1)),
                                           static_cast<uint32_t>(luaL_checkinteger(L, 2))));
  return 1;
}

// Deck.HasFormatLrig0(color, lrig_type, bits): bits 아이콘이 붙은 레벨 0 루리그 중 색과 루리그 타입(ID)이 같은 것이 있는가
int l_has_format_lrig0(lua_State* L) {
  const auto color = static_cast<uint8_t>(luaL_checkinteger(L, 1));
  const auto type = static_cast<uint32_t>(luaL_checkinteger(L, 2));
  const auto bits = static_cast<uint32_t>(luaL_checkinteger(L, 3));
  bool found = false;
  for (const auto& e : g_db->all_cards()) {
    if (!(e.type & wx::TYPE_LRIG) || e.level != 0 || e.color != color || !(e.formats & bits)) continue;
    if (std::find(e.lrig_types.begin(), e.lrig_types.end(), type) != e.lrig_types.end()) {
      found = true;
      break;
    }
  }
  lua_pushboolean(L, found);
  return 1;
}

// Deck.LrigTypeName(id): 메시지용 이름
int l_lrig_type_name(lua_State* L) {
  lua_pushstring(L, g_db->lrig_type_name(static_cast<uint32_t>(luaL_checkinteger(L, 1))).c_str());
  return 1;
}

void push_card(lua_State* L, CardDb& db, wx::Cid cid) {
  const CardEntry* e = db.entry(cid);
  lua_newtable(L);
  lua_pushinteger(L, cid);
  lua_setfield(L, -2, "cid");
  if (!e) return;
  auto set_str = [&](const char* k, const std::string& v) {
    lua_pushstring(L, v.c_str());
    lua_setfield(L, -2, k);
  };
  auto set_int = [&](const char* k, long long v) {
    lua_pushinteger(L, v);
    lua_setfield(L, -2, k);
  };
  auto set_bool = [&](const char* k, bool v) {
    lua_pushboolean(L, v);
    lua_setfield(L, -2, k);
  };
  set_int("name_key", e->name_key());  // 「같은 이름」 판정용(alias 또는 cid)
  set_int("name", e->name_key());  // 옛 formats/*.lua 호환: 예전엔 일본어 이름 문자열을 같은 키로 썼다
  set_str("label", e->name);       // 메시지용
  set_int("level", e->level);
  set_int("color", e->color);
  set_int("formats", static_cast<long long>(e->formats));
  set_bool("life_burst", e->life_burst);
  set_bool("lrig", e->type & wx::TYPE_LRIG);
  set_bool("assist", e->type & wx::TYPE_ASSIST_LRIG);
  set_bool("arts", e->type & wx::TYPE_ARTS);
  set_bool("piece", e->type & wx::TYPE_PIECE);
  set_bool("key", e->type & wx::TYPE_KEY);
  // 【チーム】·【ドリームチーム】 아이콘을 가진 피스: 카드 속성(card_props) 비트. 텍스트를 문자열로 찾지 않는다
  if (e->type & wx::TYPE_PIECE) set_bool("team_icon", db.props(cid).flags & wxtest::CardDb::kPropTeamIcon);
  set_bool("resona", e->type & wx::TYPE_RESONA);
  set_bool("signi", e->type & wx::TYPE_SIGNI);
  set_bool("spell", e->type & wx::TYPE_SPELL);
  lua_newtable(L);  // 루리그 타입 ID
  for (size_t i = 0; i < e->lrig_types.size(); ++i) {
    lua_pushinteger(L, e->lrig_types[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
  lua_setfield(L, -2, "lrig_types");
}

void push_cards(lua_State* L, CardDb& db, const std::vector<wx::Cid>& cids) {
  lua_newtable(L);
  for (size_t i = 0; i < cids.size(); ++i) {
    push_card(L, db, cids[i]);
    lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
  }
}

}  // namespace

bool MayuList::official() const { return file.size() > 14 && file.compare(file.size() - 14, 14, "_official.json") == 0; }

bool parse_mayu_list(const std::string& text, MayuList& out, std::string& err) {
  Json j;
  if (!parse_json(text, j) || !j.obj()) {
    err = "JSON 형식 오류";
    return false;
  }
  auto str = [](const Json* v) { return v && v->str() ? *v->str() : std::string(); };
  out.id = str(j.get("id"));
  out.name = str(j.get("name"));
  out.date = str(j.get("date"));
  out.base = str(j.get("base"));
  if (out.id.empty()) {
    err = "id가 없음";
    return false;
  }
  if (out.name.empty()) out.name = out.id;
  // 카드: 숫자 또는 {"cid": N, "name": "..."}(이름은 사람이 읽는 주석)
  auto cid = [](const Json& v) -> wx::Cid {
    const Json* n = v.num() ? &v : v.get("cid");
    return n && n->num() ? static_cast<wx::Cid>(*n->num()) : 0;
  };
  if (const Json* fs = j.get("formats"); fs && fs->obj())
    for (const auto& [name, f] : *fs->obj()) {
      MayuFormat m;
      if (const Json* a = f.get("banned"); a && a->arr())
        for (const auto& v : *a->arr())
          if (cid(v)) m.banned.push_back(cid(v));
      if (const Json* a = f.get("limit"); a && a->arr())
        for (const auto& v : *a->arr())
          if (const Json* n = v.get("count"); cid(v) && n && n->num()) m.limit.emplace_back(cid(v), static_cast<int>(*n->num()));
      if (const Json* a = f.get("exclusive"); a && a->arr())
        for (const auto& v : *a->arr())
          if (v.arr() && v.arr()->size() == 2 && cid((*v.arr())[0]) && cid((*v.arr())[1]))
            m.exclusive.emplace_back(cid((*v.arr())[0]), cid((*v.arr())[1]));
      out.formats.emplace_back(name, std::move(m));
    }
  return true;
}

std::vector<MayuList> resolve_mayu_lists(std::vector<MayuList> raw, std::vector<std::string>& warnings) {
  // 같은 id는 뒤가 이긴다(DB와 같은 규칙)
  std::vector<MayuList> lists;
  for (auto& l : raw) {
    auto same = std::find_if(lists.begin(), lists.end(), [&](const MayuList& o) { return o.id == l.id; });
    if (same == lists.end()) {
      lists.push_back(std::move(l));
    } else {
      warnings.push_back("繭の部屋 목록 id " + l.id + ": " + l.file + "가 " + same->file + "를 덮음");
      *same = std::move(l);
    }
  }
  auto find = [&](const std::string& id) -> const MayuList* {
    for (const auto& l : lists)
      if (l.id == id) return &l;
    return nullptr;
  };
  std::vector<MayuList> out;
  for (const auto& l : lists) {
    // base 사슬을 맨 아래부터 깐다: banned·exclusive는 합집합, limit은 위가 이긴다
    std::vector<const MayuList*> chain{&l};
    bool bad = false;
    while (!chain.back()->base.empty()) {
      const MayuList* b = find(chain.back()->base);
      if (!b || std::find(chain.begin(), chain.end(), b) != chain.end()) {
        warnings.push_back("繭の部屋 목록 " + l.id + ": base " + chain.back()->base + (b ? "가 순환" : "가 없음"));
        bad = true;
        break;
      }
      chain.push_back(b);
    }
    if (bad) continue;
    MayuList r = l;
    r.formats.clear();
    for (auto it = chain.rbegin(); it != chain.rend(); ++it)
      for (const auto& [name, f] : (*it)->formats) {
        auto slot = std::find_if(r.formats.begin(), r.formats.end(), [&](const auto& x) { return x.first == name; });
        if (slot == r.formats.end()) {
          r.formats.emplace_back(name, MayuFormat{});
          slot = r.formats.end() - 1;
        }
        MayuFormat& m = slot->second;
        m.banned.insert(m.banned.end(), f.banned.begin(), f.banned.end());
        m.exclusive.insert(m.exclusive.end(), f.exclusive.begin(), f.exclusive.end());
        for (const auto& [c, n] : f.limit) {
          std::erase_if(m.limit, [&](const auto& x) { return x.first == c; });
          m.limit.emplace_back(c, n);
        }
      }
    out.push_back(std::move(r));
  }
  std::stable_sort(out.begin(), out.end(), [](const MayuList& a, const MayuList& b) { return a.date > b.date; });
  return out;
}

const std::vector<MayuList>& mayu_lists(std::vector<std::string>* warnings) {
  static std::vector<std::string> warns;
  static const std::vector<MayuList> lists = [] {
    std::vector<MayuList> raw;
    for (const auto& dir : data_dirs()) {
      std::vector<std::filesystem::path> files;
      std::error_code ec;
      for (const auto& e : std::filesystem::directory_iterator(dir + "/lflist", ec))
        if (e.path().extension() == ".json") files.push_back(e.path());
      std::sort(files.begin(), files.end());
      for (const auto& f : files) {
        MayuList l;
        std::string err;
        if (!parse_mayu_list(read_file(f), l, err)) {
          warns.push_back(f.string() + ": " + err);
          continue;
        }
        l.file = f.filename().string();
        raw.push_back(std::move(l));
      }
    }
    return resolve_mayu_lists(std::move(raw), warns);
  }();
  if (warnings) *warnings = warns;
  return lists;
}

const MayuList* default_mayu_list() {
  for (const auto& l : mayu_lists())
    if (l.official()) return &l;
  return nullptr;
}

DeckCheck check_deck(CardDb& db, const DeckFile& deck, const MayuList* mayu) {
  DeckCheck out;
  // 저장소·개인 작업물의 formats/가 먼저, 없으면 최상위 formats/(동봉 기본값, data_dirs의 맨 앞)
  auto locate = [](const std::string& name) {
    const std::string found = find_data_file("formats", name);
    return found.empty() ? data_dir() + "/formats/" + name : found;
  };
  if (deck.format.empty()) {
    out.error = "덱 포맷이 비었음";
    return out;
  }
  // 덱 파일은 남에게서 온다(게스트 덱). 포맷 이름으로 formats/ 밖의 파일을 가리키지 못하게
  for (const char ch : deck.format)
    if (!std::isalnum(static_cast<unsigned char>(ch)) && ch != '_' && ch != '-') {
      out.error = "덱 포맷 이름에 쓸 수 없는 글자가 있음";
      return out;
    }
  const std::string common = read_file(locate("common.lua")), script = read_file(locate(deck.format + ".lua"));
  if (common.empty() || script.empty()) {
    out.error = "formats/" + deck.format + ".lua 를 못 읽음";
    return out;
  }
  lua_State* L = luaL_newstate();
  wx::open_safe_libs(L);
  g_db = &db;
  // Deck 표: 상수와 C++ 도우미
  lua_newtable(L);
  lua_pushinteger(L, kFormatKey);
  lua_setfield(L, -2, "FORMAT_KEY");
  lua_pushinteger(L, kFormatDiva);
  lua_setfield(L, -2, "FORMAT_DIVA");
  lua_pushcfunction(L, l_name_has_format);
  lua_setfield(L, -2, "NameHasFormat");
  lua_pushcfunction(L, l_has_format_lrig0);
  lua_setfield(L, -2, "HasFormatLrig0");
  lua_pushcfunction(L, l_lrig_type_name);
  lua_setfield(L, -2, "LrigTypeName");
  lua_setglobal(L, "Deck");

  auto run = [&](const std::string& code, const std::string& name) {
    if (wx::load_text(L, code, ("@formats/" + name).c_str()) || lua_pcall(L, 0, 0, 0)) {
      out.error = lua_tostring(L, -1) ? lua_tostring(L, -1) : "Lua 오류";
      return false;
    }
    return true;
  };
  if (run(common, "common.lua") && run(script, deck.format + ".lua")) {
    // check(deck) -> 문제 목록(문자열 배열)
    lua_getglobal(L, "check");
    lua_newtable(L);
    lua_pushstring(L, deck.format.c_str());
    lua_setfield(L, -2, "format");
    push_cards(L, db, deck.main);
    lua_setfield(L, -2, "main");
    push_cards(L, db, deck.lrig);
    lua_setfield(L, -2, "lrig");
    lua_newtable(L);  // start = {center = 카드, assist = {카드...}}
    if (deck.start_center) {
      push_card(L, db, deck.start_center);
      lua_setfield(L, -2, "center");
    }
    push_cards(L, db, deck.start_assists);
    lua_setfield(L, -2, "assist");
    lua_setfield(L, -2, "start");
    // deck.mayu = {name, banned = {[name_key] = true}, limit = {[name_key] = 장수}, exclusive = {{name_key, name_key}, ...}}
    const MayuFormat* mf = nullptr;
    if (mayu)
      for (const auto& [name, f] : mayu->formats)
        if (name == deck.format) mf = &f;
    if (mf) {
      auto key = [&](wx::Cid c) -> lua_Integer {
        const CardEntry* e = db.entry(c);
        return e ? e->name_key() : c;
      };
      lua_newtable(L);
      lua_pushstring(L, mayu->name.c_str());
      lua_setfield(L, -2, "name");
      lua_newtable(L);
      for (wx::Cid c : mf->banned) {
        lua_pushboolean(L, 1);
        lua_rawseti(L, -2, key(c));
      }
      lua_setfield(L, -2, "banned");
      lua_newtable(L);
      for (const auto& [c, n] : mf->limit) {
        lua_pushinteger(L, n);
        lua_rawseti(L, -2, key(c));
      }
      lua_setfield(L, -2, "limit");
      lua_newtable(L);
      for (size_t i = 0; i < mf->exclusive.size(); ++i) {
        lua_newtable(L);
        lua_pushinteger(L, key(mf->exclusive[i].first));
        lua_rawseti(L, -2, 1);
        lua_pushinteger(L, key(mf->exclusive[i].second));
        lua_rawseti(L, -2, 2);
        lua_rawseti(L, -2, static_cast<lua_Integer>(i + 1));
      }
      lua_setfield(L, -2, "exclusive");
      lua_setfield(L, -2, "mayu");
    }
    if (lua_pcall(L, 1, 1, 0)) {
      out.error = lua_tostring(L, -1) ? lua_tostring(L, -1) : "Lua 오류";
    } else if (lua_istable(L, -1)) {
      const lua_Integer n = static_cast<lua_Integer>(lua_rawlen(L, -1));
      for (lua_Integer i = 1; i <= n; ++i) {
        lua_rawgeti(L, -1, i);
        if (const char* s = lua_tostring(L, -1)) out.problems.push_back(s);
        lua_pop(L, 1);
      }
      out.ok = out.problems.empty();
    } else {
      out.error = "check()가 목록을 돌려주지 않음";
    }
  }
  lua_close(L);
  g_db = nullptr;
  // 양면 카드는 앞면으로 넣는다. 뒷면은 덱 구축에서 보지 않는다(WXDi-P16-001A FAQ 2)
  std::vector<wx::Cid> seen;
  for (const auto* part : {&deck.main, &deck.lrig})
    for (wx::Cid cid : *part)
      if (wx::Cid f = db.front_of(cid); f && std::find(seen.begin(), seen.end(), cid) == seen.end()) {
        seen.push_back(cid);
        out.problems.push_back("「" + db.text_of(cid).name + "」는 양면 카드의 뒷면이라 덱에 넣을 수 없다(앞면 「" +
                               db.text_of(f).name + "」로 넣는다)");
        out.ok = false;
      }
  return out;
}

}  // namespace wxtest
