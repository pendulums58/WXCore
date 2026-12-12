// 덱 에디터의 데이터 쪽: 카드 목록, 덱 파일 저장·다시 읽기
#include <filesystem>

#include <sqlite3.h>

#include "card_db.h"
#include "deck_check.h"
#include "json.h"
#include "test.h"

TEST_CASE("deck file: 저장한 덱을 다시 읽으면 같은 덱(판본 idx도 그대로)", "AGENTS.md: 덱 파일은 decks/*.json") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  for (const char* name : {"WXDi-D01_ancient_surprise", "WDK09_blue_umr"}) {
    wxtest::DeckFile a, b;
    std::string err;
    CHECK(wxtest::load_deck(wxtest::data_dir() + "/decks/" + name + ".json", db, a, err));
    const std::string path = (std::filesystem::temp_directory_path() / (std::string("wx_deck_") + name + ".json")).string();
    CHECK(wxtest::save_deck(path, a, err));
    CHECK(wxtest::load_deck(path, db, b, err));
    CHECK(a.name == b.name && a.format == b.format);
    CHECK(a.main == b.main && a.lrig == b.lrig);
    CHECK(a.start_center == b.start_center && a.start_assists == b.start_assists);
    for (size_t i = 0; i < a.main.size(); ++i) CHECK(a.print_of(false, i) == b.print_of(false, i));
    for (size_t i = 0; i < a.lrig.size(); ++i) CHECK(a.print_of(true, i) == b.print_of(true, i));
    std::filesystem::remove(path);
  }
}

TEST_CASE("deck file: 카드 목록은 토큰·코인을 빼고, 포맷 아이콘을 단다", "용어집: デッキ, 포맷 FAQ") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  const auto& all = db.all_cards();
  CHECK(!all.empty());  // 전체 DB든 덱 카드만 넣은 DB(build_db.py --decks)든
  bool token = false;
  for (const auto& e : all) token |= (e.type & (wx::TYPE_TOKEN | wx::TYPE_COIN)) != 0;
  CHECK(!token);
  // WXDi-D01-001(디바 스타터)은 디바 아이콘, WDK09-005는 키 아이콘
  const wxtest::CardEntry* d01 = db.entry(wxtest::card_no_cid("WXDi-D01-001"));
  const wxtest::CardEntry* k09 = db.entry(wxtest::card_no_cid("WDK09-005"));
  CHECK(d01 && (d01->formats & wxtest::kFormatDiva));
  CHECK(k09 && (k09->formats & wxtest::kFormatKey));
  CHECK(d01 && !d01->name_ja.empty());
}

TEST_CASE("data: 나중에 연 DB가 같은 cid를 덮는다(expansions가 repositories보다 우선)", "결정 2026-11-22: repositories·expansions") {
  const std::string base = wxtest::data_dir() + "/wixoss.db";
  const std::string copy = (std::filesystem::temp_directory_path() / "wx_override.db").string();
  std::error_code ec;
  std::filesystem::copy_file(base, copy, std::filesystem::copy_options::overwrite_existing, ec);
  CHECK(!ec);
  wxtest::CardDb probe;
  CHECK(probe.open(base));
  const wx::Cid cid = wxtest::card_no_cid("WDK09-011");
  wx::CardData before;
  CHECK(probe.read(cid, before));
  {
    sqlite3* db = nullptr;
    CHECK(sqlite3_open(copy.c_str(), &db) == SQLITE_OK);
    const std::string sql = "UPDATE cards SET power=99999 WHERE cid=" + std::to_string(cid);
    CHECK(sqlite3_exec(db, sql.c_str(), nullptr, nullptr, nullptr) == SQLITE_OK);
    sqlite3_close(db);
  }
  {
    wxtest::CardDb db;
    CHECK(db.open(base) && db.open(copy));
    wx::CardData after;
    CHECK(db.read(cid, after) && after.power == 99999 && before.power != 99999);
    const wxtest::CardEntry* e = db.entry(cid);
    CHECK(e && e->power == 99999);
    CHECK(db.all_cards().size() == probe.all_cards().size());  // 같은 cid는 하나로
  }  // 지우기 전에 닫는다(Windows는 열린 파일을 못 지운다)
  CHECK(!wxtest::find_data_file("script", "c" + std::to_string(cid) + ".lua").empty());
  std::filesystem::remove(copy, ec);
}

TEST_CASE("data: 최상단 → repositories/*/ → expansions/ 바로 밑(YGOPro식, expansions 하위 폴더는 안 읽는다)", "결정 2026-11-22: YGOPro식 위치") {
  namespace fs = std::filesystem;
  const fs::path sub = fs::path(wxtest::data_dir()) / "expansions" / "_wx_test_sub";
  std::error_code ec;
  fs::create_directories(sub, ec);
  const auto dirs = wxtest::data_dirs();
  fs::remove(sub, ec);
  CHECK(dirs.size() >= 2);
  CHECK(dirs.front() == wxtest::data_dir());
  CHECK(dirs.back() == wxtest::data_dir() + "/expansions");
  for (size_t i = 1; i + 1 < dirs.size(); ++i)
    CHECK(fs::path(dirs[i]).parent_path().filename() == "repositories");
  // 공식 DB·스크립트는 최상단
  CHECK(fs::exists(fs::path(wxtest::data_dir()) / "wixoss.db"));
  CHECK(!wxtest::find_data_file("script", "utility.lua").empty());
}

TEST_CASE("data: 한글 폴더 안의 DB도 연다(경로는 UTF-8, utf8.manifest)", "버그: 한글 경로에서 unable to open database file") {
  namespace fs = std::filesystem;
  const fs::path dir = fs::temp_directory_path() / fs::path(u8"wx_위크로스_경로");
  std::error_code ec;
  fs::create_directories(dir, ec);
  CHECK(!ec);
  fs::copy_file(fs::path(wxtest::data_dir()) / "wixoss.db", dir / "wixoss.db", fs::copy_options::overwrite_existing, ec);
  CHECK(!ec);
  {
    wxtest::CardDb db;
    CHECK(db.open((dir / "wixoss.db").string()));  // open_all·data_dirs와 같은 변환
    CHECK(db.entry(wxtest::card_no_cid("WDK09-005")) != nullptr);
  }
  fs::remove_all(dir, ec);
}

TEST_CASE("data: 효과 설명 번호 → 문장(능력 줄·모드 str·라이프 버스트, 【使用条件】은 본문과 한 덩어리)", "설계: 효과 설명 문자열") {
  // 한국어판 DB라 아이콘 코드는 한글(결정 2026-12-13)
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  auto ability = [](wx::Cid cid, uint32_t n) { return cid * 32 + 16 + n; };
  // WXDi-D01-010: 【出】 두 개
  const wx::Cid down = wxtest::card_no_cid("WXDi-D01-010");
  CHECK(db.desc_text(ability(down, 0)).rfind("【출】：", 0) == 0);
  CHECK(db.desc_text(ability(down, 1)).rfind("【출】《청》《무》", 0) == 0);
  CHECK(db.desc_text(ability(down, 2)).empty());
  // WDK09-022: 모드 ①② → str 0·1
  const wx::Cid modes = wxtest::card_no_cid("WDK09-022");
  CHECK(db.desc_text(modes * 32 + 0).rfind("①", 0) == 0);
  CHECK(db.desc_text(modes * 32 + 1).rfind("②", 0) == 0);
  // WXDi-D01-011: 【使用条件】 + 본문이 능력 하나
  const wx::Cid cond = wxtest::card_no_cid("WXDi-D01-011");
  CHECK(db.desc_text(ability(cond, 0)).rfind("【사용 조건】", 0) == 0);
  CHECK(db.desc_text(ability(cond, 1)).empty());
  // WD01-017: 라이프 버스트(slot 31)
  CHECK(!db.desc_text(wxtest::card_no_cid("WD01-017") * 32 + 31).empty());
  CHECK(db.desc_text(0).empty());
}

TEST_CASE("deck file: 카드 번호로 된 옛 형식은 읽지 않고 이유를 알린다", "결정 2026-11-23: 덱 파일 cid + idx") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  wxtest::DeckFile d;
  std::string err;
  CHECK(!wxtest::load_deck_text(R"({"name":"x","format":"key","lrig":{"WDK09-005":1},"main":{}})", db, d, err));
  CHECK(err.find("옛 덱 형식") != std::string::npos);
  err.clear();
  CHECK(!wxtest::load_deck_text(R"({"name":"x","format":"key","lrig":[[999999,1]],"main":[]})", db, d, err));
  CHECK(err.find("모르는 카드 cid") != std::string::npos);
}

TEST_CASE("deck file: 같은 카드도 장마다 판본을 따로 저장한다", "결정 2026-11-23: 판본은 장마다") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  wxtest::DeckFile a, b;
  std::string err;
  CHECK(wxtest::load_deck(wxtest::data_dir() + "/decks/WD01_white_hope.json", db, a, err));
  const wx::Cid o = wxtest::card_no_cid("WD01-017");  // サーバント Ｏ: 판본이 많다
  CHECK(db.print_count(o) > 3);
  a.main_idx.assign(a.main.size(), 1);
  int k = 0;
  for (size_t i = 0; i < a.main.size(); ++i)
    if (a.main[i] == o) a.main_idx[i] = ++k;  // 4장을 판본 1·2·3·4로
  CHECK(k == 4);
  const std::string path = (std::filesystem::temp_directory_path() / "wx_deck_prints.json").string();
  CHECK(wxtest::save_deck(path, a, err));
  CHECK(wxtest::load_deck(path, db, b, err));
  std::vector<int> pa, pb;
  for (size_t i = 0; i < a.main.size(); ++i)
    if (a.main[i] == o) pa.push_back(a.print_of(false, i));
  for (size_t i = 0; i < b.main.size(); ++i)
    if (b.main[i] == o) pb.push_back(b.print_of(false, i));
  CHECK((pa == std::vector<int>{1, 2, 3, 4}) && pa == pb);
  std::filesystem::remove(path);
}

TEST_CASE("json: 깨진 JSON은 예외·무한 재귀 없이 거부한다", "점검 2026-11-24 #4-1") {
  wxtest::Json j;
  for (const std::string bad : {std::string("[-]"), std::string("[99999999999999999999]"), std::string("[\"\\u12\"]"), std::string("[\"\\uzzzz\"]"),
                                std::string("[\"abc"), std::string("[\"abc\\"), std::string(100000, '['), std::string("{\"a\":")})
    CHECK(!wxtest::parse_json(bad, j));
  CHECK(wxtest::parse_json("[\"a\\tb\\u0041\", -12]", j) && *(*j.arr())[0].str() == "a\tbA" && *(*j.arr())[1].num() == -12);
}

TEST_CASE("덱: 말이 안 되는 장수와 포맷 이름은 거부한다", "점검 2026-11-24 #4-1, #3-3") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  for (const char* text : {R"({"format":"allstar","main":[[73,1000000000]]})", R"({"format":"allstar","main":[[73,-1]]})"}) {
    wxtest::DeckFile d;
    std::string err;
    CHECK(!wxtest::load_deck_text(text, db, d, err, "덱") && d.main.empty());
  }
  wxtest::DeckFile d;
  d.format = "../formats/allstar";
  CHECK(!wxtest::check_deck(db, d).error.empty());
}

TEST_CASE("deck file: 빈 덱(시작 루리그 없음)도 저장하고 다시 읽는다", "버그: 아무것도 안 넣고 저장한 덱을 못 읽음(center 0)") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  wxtest::DeckFile a, b;
  a.name = "빈 덱";
  a.format = "key";
  std::string err;
  const std::string path = (std::filesystem::temp_directory_path() / "wx_deck_empty.json").string();
  CHECK(wxtest::save_deck(path, a, err));
  CHECK(wxtest::load_deck(path, db, b, err));
  CHECK(err.empty());
  CHECK(b.name == "빈 덱" && b.main.empty() && b.lrig.empty() && b.start_center == 0 && b.start_assists.empty());
  std::filesystem::remove(path);
}

TEST_CASE("deck file: 덱 폴더가 없으면 저장할 때 만든다", "배포판에 decks/를 넣지 않음(사용자 결정 2026-12-03)") {
  wxtest::DeckFile a;
  a.name = "새 덱";
  a.format = "key";
  std::string err;
  const auto dir = std::filesystem::temp_directory_path() / "wx_no_decks_dir";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  CHECK(wxtest::save_deck((dir / "decks" / "a.json").string(), a, err));
  CHECK(std::filesystem::exists(dir / "decks" / "a.json"));
  std::filesystem::remove_all(dir, ec);
}
