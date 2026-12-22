// 카드 텍스트 아이콘 매핑(frame/icon_text.cpp). 화면 없이 토큰 나누기만
#include <filesystem>
#include <fstream>

#include "icon_text.h"
#include "test.h"

TEST_CASE("icons: 매핑된 토큰만 그림으로, 같은 자리에서는 가장 긴 토큰, 나머지는 원문", "결정 2026-11-22: 키워드 아이콘") {
  wxframe::IconMap m;
  CHECK(m.add(R"({"_note": "설명", "【出】": "arrival.png", "【チーム】": "team.png", "【チーム出】": "arrival_team.png",
                  "《コインアイコン》": "coin.png"})",
              "D:/icons", false));
  CHECK(m.size() == 4);  // "_note"는 건너뛴다
  const auto s = m.split("【チーム出】《コインアイコン》：《燃盛　遊月・鍵》を得る。");
  CHECK(s.size() == 3);
  CHECK(s[0].image.find("arrival_team.png") != std::string::npos && s[0].text.empty());
  CHECK(s[1].image.find("coin.png") != std::string::npos);
  CHECK(s[2].image.empty() && s[2].text == "：《燃盛　遊月・鍵》を得る。");  // 카드 이름 인용은 그대로
  CHECK(m.split("글자만").size() == 1);
}

TEST_CASE("icons: 데이터 폴더 순서대로 읽고 뒤가 덮는다, 그림 파일이 없는 토큰은 원문 그대로", "결정 2026-11-22: 키워드 아이콘") {
  namespace fs = std::filesystem;
  const fs::path base = fs::temp_directory_path() / "wx_icons_case";
  std::error_code ec;
  fs::remove_all(base, ec);
  for (const char* d : {"a/icons", "b/icons"}) fs::create_directories(base / d, ec);
  std::ofstream(base / "a/icons/icons.json") << R"({"【出】": "a.png", "【自】": "missing.png"})";
  std::ofstream(base / "a/icons/a.png") << "x";
  std::ofstream(base / "b/icons/icons.json") << R"({"【出】": "b.png"})";
  std::ofstream(base / "b/icons/b.png") << "x";
  wxframe::IconMap m;
  CHECK(m.load({(base / "a").string(), (base / "b").string(), (base / "none").string()}) == 2);
  CHECK(m.size() == 1);  // 【自】는 그림이 없어 매핑하지 않는다
  const auto s = m.split("【出】【自】");
  CHECK(s.size() == 2 && s[0].image.find("b.png") != std::string::npos && s[1].text == "【自】");
  fs::remove_all(base, ec);
}

TEST_CASE("icons: 《白×0》·《白0》·《コイン×1》은 아이콘 + 수, 그 아이콘 매핑이 없으면 원문 그대로", "카드 텍스트 아이콘(코스트 수량)") {
  wxframe::IconMap m;
  CHECK(m.add(R"({"《白》": "white.png", "《コインアイコン》": "coin.png", "《ダウン》": "down.png"})", "D:/icons", false));
  const auto s = m.split("《ダウン》《白×0》《白２》《コイン×1》：《赤×2》《白》");
  CHECK(s.size() == 6);
  if (s.size() != 6) return;
  CHECK(s[0].image.find("down.png") != std::string::npos && s[0].count.empty());
  CHECK(s[1].image.find("white.png") != std::string::npos && s[1].count == "0");
  CHECK(s[2].image.find("white.png") != std::string::npos && s[2].count == "2");  // 전각 숫자도
  CHECK(s[3].image.find("coin.png") != std::string::npos && s[3].count == "1");
  CHECK(s[4].image.empty() && s[4].text == "：《赤×2》");  // 《赤》 매핑이 없으면 그대로
  CHECK(s[5].image.find("white.png") != std::string::npos && s[5].count.empty());
}

TEST_CASE("icons: 한글 코드 《무×1》·《코인×1》도 아이콘 + 수, ×는 영문 x로 써도 된다(뒤에 수가 있을 때만)", "결정 2026-12-13: 한국어판 아이콘 코드 한글") {
  wxframe::IconMap m;
  CHECK(m.add(R"({"【출】": "arrival.png", "《무》": "null.png", "《코인 아이콘》": "coin.png"})", "D:/icons", false));
  const auto s = m.split("【출】《무×1》《무x2》《코인×1》《무x》");
  CHECK(s.size() == 5);
  if (s.size() != 5) return;
  CHECK(s[0].image.find("arrival.png") != std::string::npos);
  CHECK(s[1].image.find("null.png") != std::string::npos && s[1].count == "1");
  CHECK(s[2].image.find("null.png") != std::string::npos && s[2].count == "2");
  CHECK(s[3].image.find("coin.png") != std::string::npos && s[3].count == "1");
  CHECK(s[4].image.empty() && s[4].text == "《무x》");  // x 뒤에 수가 없으면 원문
}

TEST_CASE("icons: 영어 코드 《Colorless×1》·《Coin×1》도 아이콘 + 수", "결정 2026-12-22: 영어판 아이콘 코드(tools/icon_codes_en.json)") {
  wxframe::IconMap m;
  CHECK(m.add(R"({"【Enter】": "arrival.png", "《Colorless》": "null.png", "《Coin》": "coin.png", "《1/Turn》": "turn1.png"})", "D:/icons", false));
  const auto s = m.split("【Enter】《1/Turn》《Colorless×1》《Coin×1》");
  CHECK(s.size() == 4);
  if (s.size() != 4) return;
  CHECK(s[0].image.find("arrival.png") != std::string::npos && s[1].image.find("turn1.png") != std::string::npos);
  CHECK(s[2].image.find("null.png") != std::string::npos && s[2].count == "1");
  CHECK(s[3].image.find("coin.png") != std::string::npos && s[3].count == "1");
}

TEST_CASE("icons: 매핑은 하나, 그림은 lang/<언어>/icons/에 같은 이름이 있으면 그것, 없으면 icons/", "결정 2026-12-13: 언어별 아이콘 그림") {
  namespace fs = std::filesystem;
  const fs::path base = fs::temp_directory_path() / "wx_icon_dirs_case";
  std::error_code ec;
  fs::remove_all(base, ec);
  fs::create_directories(base / "icons", ec);
  fs::create_directories(base / "lang/ko/icons", ec);
  std::ofstream(base / "icons/icons.json") << R"({"【出】": "arrival.png", "【출】": "arrival.png", "【自】": "auto.png"})";
  for (const char* f : {"icons/arrival.png", "icons/auto.png", "lang/ko/icons/arrival.png"}) std::ofstream(base / f) << "x";
  wxframe::IconMap ko, ja;
  CHECK(ko.load({base.string()}, "ko") == 1);
  CHECK(ja.load({base.string()}, "ja") == 1);
  const auto k = ko.split("【出】【출】【自】");
  CHECK(k.size() == 3 && k[0].image.find("lang") != std::string::npos && k[1].image == k[0].image);
  CHECK(k.size() == 3 && k[2].image.find("lang") == std::string::npos);  // 한글 그림이 없으면 공식 그림
  const auto j = ja.split("【出】");
  CHECK(j.size() == 1 && j[0].image.find("lang") == std::string::npos);
  fs::remove_all(base, ec);
}
