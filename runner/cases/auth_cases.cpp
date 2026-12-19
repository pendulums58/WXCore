// 비공개 저장소 토큰·카드 그림 받기 설정(네트워크 없이)
#include <filesystem>
#include <fstream>

#include "auth.h"
#include "deck_board.h"
#include "json.h"
#include "pic_downloader.h"
#include "test.h"

namespace fs = std::filesystem;

TEST_CASE("auth: 토큰 키는 저장소마다(git 주소와 raw 그림 주소가 같은 키), GitHub 밖은 호스트", "설계: 비공개 저장소·토큰") {
  CHECK(wxframe::auth_key("https://github.com/Pendulums58/WXCore_Pics") == "github.com/pendulums58/wxcore_pics");
  CHECK(wxframe::auth_key("https://github.com/pendulums58/WXCore_Pics.git") == "github.com/pendulums58/wxcore_pics");
  CHECK(wxframe::auth_key("https://raw.githubusercontent.com/pendulums58/WXCore_Pics/main/pics/{cid}.jpg") ==
        "github.com/pendulums58/wxcore_pics");
  CHECK(wxframe::auth_key("https://github.com/a/b") != wxframe::auth_key("https://github.com/a/c"));
  CHECK(wxframe::auth_key("https://pics.example.com:8443/x/{cid}.jpg") == "pics.example.com");
  CHECK(wxframe::auth_key("http://github.com/a/b").empty());
  // 같은 주인: 카드 DB 저장소와 그림 저장소에 토큰 하나를 같이 쓴다(토큰 창의 체크박스)
  CHECK(wxframe::auth_owner(wxframe::auth_key("https://github.com/Pendulums58/WXCore_CardDB")) == "pendulums58");
  CHECK(wxframe::auth_owner(wxframe::auth_key("https://raw.githubusercontent.com/pendulums58/WXCore_Pics/main/pics/{cid}.jpg")) ==
        "pendulums58");
  CHECK(wxframe::auth_owner("pics.example.com").empty());
  CHECK(wxframe::auth_header("https://raw.githubusercontent.com/a/b/main/1.jpg", "T") == "Authorization: token T");
  CHECK(wxframe::auth_header("https://pics.example.com/1.jpg", "T") == "Authorization: Bearer T");
}

TEST_CASE("auth: 토큰은 자격 증명 관리자에 저장·읽기·지우기, 다시 묻지 않기 목록은 파일", "설계: 비공개 저장소·토큰") {
  const std::string key = "test.wx-runner.invalid";
  wxframe::token_erase(key);
  std::string t;
  CHECK(!wxframe::token_get(key, t) && t.empty());
  CHECK(wxframe::token_set(key, "ghp_test123"));
  CHECK(wxframe::token_get(key, t) && t == "ghp_test123");
  CHECK(wxframe::token_set(key, "ghp_test456"));  // 바꾸기
  CHECK(wxframe::token_get(key, t) && t == "ghp_test456");
  wxframe::token_erase(key);
  CHECK(!wxframe::token_get(key, t));
  CHECK(!wxframe::token_set("", "x") && !wxframe::token_set(key, ""));

  const fs::path file = fs::temp_directory_path() / "wx_auth_skip.json";
  CHECK(wxframe::save_auth_skip(file.string(), {"github.com/a/b", "pics.example.com"}));
  const auto keys = wxframe::load_auth_skip(file.string());
  CHECK(keys.size() == 2 && keys.count("github.com/a/b") && keys.count("pics.example.com"));
  fs::remove(file);
  CHECK(wxframe::load_auth_skip(file.string()).empty());
}

TEST_CASE("auth: 토큰이 거절되면 이유를 구분해 보여 준다(틀린 토큰 / 저장소 권한 없음 / 내용 읽기 권한 없음 / 네트워크)", "사용자 지시 2026-12-02: 오류 이유는 보여 준다") {
  const std::string key = "github.com/pendulums58/wxcore_carddb";
  CHECK(wxframe::token_message(401, 0, key).find("맞지 않거나 만료") != std::string::npos);
  // fine-grained 토큰의 기본값(공개 저장소만)이면 비공개 저장소가 404로 보인다
  const std::string no_repo = wxframe::token_message(200, 404, key);
  CHECK(no_repo.find("pendulums58/wxcore_carddb 권한이 없다") != std::string::npos && no_repo.find("Repository access") != std::string::npos);
  CHECK(wxframe::token_message(200, 403, key) == no_repo);
  CHECK(wxframe::token_message(200, 200, key).find("Contents") != std::string::npos);
  CHECK(wxframe::token_message(0, 0, key).find("네트워크") != std::string::npos);
  CHECK(wxframe::token_message(200, 0, key).find("네트워크") != std::string::npos);
}

TEST_CASE("pics: configs.json의 urls에서 그림 주소를 읽는다(https·{cid}·.jpg/.png만), {cid}는 판본 stem", "설계: 카드 그림 받기") {
  const fs::path file = fs::temp_directory_path() / "wx_pic_config.json";
  std::ofstream(file, std::ios::binary) << R"({"repos": [], "urls": [
    {"url": "https://raw.githubusercontent.com/a/Pics/main/pics/{cid}.jpg", "type": "pic", "name": "공식 그림"},
    {"url": "https://example.com/{cid}.png", "type": "pic"},
    {"url": "https://example.com/field/{cid}.jpg", "type": "field"},
    {"url": "http://example.com/{cid}.jpg", "type": "pic"},
    {"url": "https://example.com/pics/1.jpg", "type": "pic"},
    {"url": "https://example.com/{cid}.webp", "type": "pic"}]})";
  std::vector<wxframe::PicSource> out;
  std::string err;
  CHECK(wxframe::load_pic_sources(file.string(), out, err));
  CHECK(out.size() == 2 && !err.empty());
  CHECK(out.size() == 2 && out[0].name == "공식 그림" && out[0].key == "github.com/a/pics");
  CHECK(out.size() == 2 && out[1].name == out[1].url && out[1].key == "example.com");
  // 메모장으로 저장해 UTF-8 BOM이 붙어도 읽는다
  std::ofstream(file, std::ios::binary) << "\xEF\xBB\xBF" R"({"urls": [{"url": "https://example.com/{cid}.jpg", "type": "pic"}]})";
  out.clear();
  CHECK(wxframe::load_pic_sources(file.string(), out, err) && out.size() == 1);
  fs::remove(file);
  CHECK(wxframe::pic_url("https://x/pics/{cid}.jpg", "123") == "https://x/pics/123.jpg");
  CHECK(wxframe::pic_url("https://x/pics/{cid}.jpg", "123_2") == "https://x/pics/123_2.jpg");
}

TEST_CASE("board: 덱 게시판 주소(urls의 type \"board\", https만), 서버 응답 읽기, 보낼 JSON 문자열", "설계: 덱 게시판") {
  const fs::path file = fs::temp_directory_path() / "wx_board_config.json";
  std::ofstream(file, std::ios::binary) << R"({"urls": [{"url": "https://x/{cid}.jpg", "type": "pic"},
    {"url": "http://x/board", "type": "board"}, {"url": "https://relay.example/board", "type": "board"}]})";
  CHECK(wxframe::board_url(file.string()) == "https://relay.example/board");
  std::ofstream(file, std::ios::binary) << R"({"urls": []})";
  CHECK(wxframe::board_url(file.string()).empty());
  fs::remove(file);
  std::vector<wxframe::BoardPost> posts;
  bool more = false;
  const std::string list = R"({"posts": [{"id": 3, "title": "적 덱", "author": "시안", "format": "diva", "likes": 2, "created": 1797678679},
    {"title": "id 없음"}], "more": true})";
  CHECK(wxframe::parse_board_list(list, posts, more));
  CHECK(posts.size() == 1 && posts[0].id == 3 && posts[0].title == "적 덱" && posts[0].likes == 2 && more);
  CHECK(!wxframe::parse_board_list(R"({"error": "x"})", posts, more));
  wxframe::BoardPost post;
  const std::string one = R"({"id": 3, "title": "t", "author": "a", "format": "key", "body": "줄1\n줄2", "deck": "{\"main\":[]}", "likes": 0})";
  CHECK(wxframe::parse_board_post(one, post));
  CHECK(post.body == "줄1\n줄2" && post.deck == R"({"main":[]})" && post.format == "key");
  CHECK(wxframe::board_error(R"({"error": "비밀번호가 틀림"})") == "비밀번호가 틀림");
  CHECK(wxframe::board_error(R"({"id": 1})").empty());
  // 보낼 때: 따옴표·역슬래시·줄 바꿈은 이스케이프, 다른 제어 문자는 뺀다. 되읽으면 같다(탭 제외)
  const std::string text = "a\"b\\c\n\td";
  const std::string quoted = wxframe::json_quote(text);
  const std::string expected = R"("a\"b\\c\nd")";  // 매크로 안의 원시 문자열은 MSVC가 못 읽는다
  CHECK(quoted == expected);
  wxtest::Json j;
  CHECK(wxtest::parse_json(quoted, j) && j.str() && *j.str() == "a\"b\\c\nd");
}
