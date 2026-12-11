// 화면 문자열(유프로 strings.conf): 프레임 문구는 lang/<언어>/strings.conf의 !system, 응답 거부 사유는 !retry
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>

#include "card_db.h"
#include "request.h"
#include "strings.h"
#include "test.h"
#include "wx_api.h"

namespace {

// 주석·문자 리터럴을 건너뛰고 문자열 리터럴 안에 한글(U+AC00~D7A3, UTF-8 첫 바이트 EA~ED)이 있는 곳 수
int hangul_literals(const std::string& s, std::string& first) {
  int n = 0;
  for (size_t i = 0; i < s.size(); ++i) {
    if (s.compare(i, 2, "//") == 0) {
      i = s.find('\n', i);
      if (i == std::string::npos) break;
    } else if (s.compare(i, 2, "/*") == 0) {
      i = s.find("*/", i + 2);
      if (i == std::string::npos) break;
      ++i;
    } else if (s[i] == '\'') {
      for (++i; i < s.size() && s[i] != '\''; ++i)
        if (s[i] == '\\') ++i;
    } else if (s[i] == '"') {
      const size_t start = i;
      bool hangul = false;
      for (++i; i < s.size() && s[i] != '"'; ++i) {
        if (s[i] == '\\') ++i;
        else if (static_cast<unsigned char>(s[i]) >= 0xEA && static_cast<unsigned char>(s[i]) <= 0xED) hangul = true;
      }
      const size_t eol = s.rfind('\n', start), end = s.find('\n', start);
      if (hangul && s.substr(eol + 1, end - eol - 1).find("wxstr 제외") == std::string::npos) {
        if (!n) first = s.substr(start, i - start + 1);
        ++n;
      }
    }
  }
  return n;
}

}  // namespace

TEST_CASE("frame/의 화면 문구는 소스에 없고 strings.conf에 있다(tools/frame_strings.py)", "결정 2026-12-11: 유프로식 strings.conf") {
  namespace fs = std::filesystem;
  const fs::path dir = fs::path(WX_CASES_DIR) / ".." / ".." / "frame";
  int total = 0;
  for (const auto& e : fs::directory_iterator(dir)) {
    const auto ext = e.path().extension();
    if ((ext != ".cpp" && ext != ".h") || e.path().stem() == "strings") continue;
    std::ifstream f(e.path(), std::ios::binary);
    std::stringstream ss;
    ss << f.rdbuf();
    std::string first;
    if (const int n = hangul_literals(ss.str(), first)) {
      std::printf("    %s: 한국어 리터럴 %d곳(첫 %s)\n", e.path().filename().string().c_str(), n, first.c_str());
      total += n;
    }
  }
  CHECK(total == 0);
}

TEST_CASE("strings.conf: !system 문구를 읽고 C 이스케이프를 푼다. 없는 번호는 #번호", "결정 2026-12-11: 유프로식 strings.conf") {
  CHECK(std::string(wxstr(999999)) == "#999999");
  int found = 0;
  for (int id = 1000; id < 1100; ++id) found += wxstr(id)[0] != '#';
  CHECK(found == 100);
}

TEST_CASE("응답 거부 사유: 모든 WX_RETRY_*에 !retry 문장이 있고 %d는 숫자로", "결정 2026-12-11: MSG_RETRY는 사유 번호(스키마 8)") {
  for (int code = 1; code <= WX_RETRY_RESONA_ZONE; ++code) {
    const std::string s = wxretry(code, 2);
    if (s[0] == '#') std::printf("    !retry %d 없음\n", code);
    CHECK(s[0] != '#');
    CHECK(s == wx::retry_text(wx::Retry{static_cast<uint16_t>(code), 2}));  // 코어의 로그 문장과 같다(한국어)
  }
  CHECK(wxretry(WX_RETRY_GUARD_PER, 3) == "가드 한 번에 3장을 버려야 함");
}
