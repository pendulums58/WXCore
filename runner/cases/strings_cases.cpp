// 화면 문자열(유프로 strings.conf): 프레임 문구는 lang/<언어>/strings.conf의 !system, 응답 거부 사유는 !retry
#include <filesystem>
#include <fstream>
#include <iterator>
#include <map>
#include <regex>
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
  // frame/ 소스가 부르는 wxstr(번호)는 모두 strings.conf에 있다(쓰는 문구를 지우지 않았다)
  namespace fs = std::filesystem;
  static const std::regex re(R"(wxstr\((\d+)\))");
  int calls = 0, missing = 0;
  for (const auto& e : fs::directory_iterator(fs::path(WX_CASES_DIR) / ".." / ".." / "frame")) {
    std::ifstream f(e.path(), std::ios::binary);
    const std::string s((std::istreambuf_iterator<char>(f)), {});
    for (std::sregex_iterator it(s.begin(), s.end(), re), end; it != end; ++it, ++calls)
      if (wxstr(std::stoi((*it)[1]))[0] == '#' && ++missing <= 5) std::printf("    없는 번호: %s\n", (*it)[1].str().c_str());
  }
  CHECK(calls > 500 && missing == 0);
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

TEST_CASE("strings.conf 일본어판·영어판: 모든 번호가 ko에 있고 서식(%s·%d·이스케이프)과 앞뒤 공백이 같다", "결정 2026-12-13: 표시 언어 설정") {
  // 번호 → 문장(!system·!retry). ko에 새로 생긴 번호가 ja에 없으면 ko를 쓰므로 그건 괜찮다
  auto read = [](const char* lang) {
    std::map<std::string, std::string> out;
    std::ifstream f(std::string(WX_CASES_DIR) + "/../../lang/" + lang + "/strings.conf", std::ios::binary);
    for (std::string line; std::getline(f, line);) {
      if (!line.empty() && line.back() == '\r') line.pop_back();
      if (line.rfind("!system ", 0) != 0 && line.rfind("!retry ", 0) != 0) continue;
      const size_t a = line.find(' '), b = line.find(' ', a + 1);
      if (b != std::string::npos) out[line.substr(0, b)] = line.substr(b + 1);
    }
    return out;
  };
  // printf 서식(%s·%.1f·%zu·%llu·%%)과 C 이스케이프(\n·\0)만 차례대로
  auto marks = [](const std::string& s) {
    static const std::regex re(R"(%[-.0-9]*(zu|llu|[sduf%])|\\[n0t])");
    std::string m;
    for (std::sregex_iterator it(s.begin(), s.end(), re), end; it != end; ++it) m += it->str();
    return m;
  };
  const auto ko = read("ko");
  int bad = 0;
  for (const char* lang : {"ja", "en"}) {
    const auto tr = read(lang);
    CHECK(tr.size() > 600);
    for (const auto& [key, text] : tr) {
      auto it = ko.find(key);
      const bool ok = it != ko.end() && marks(it->second) == marks(text) && (it->second.front() == ' ') == (text.front() == ' ') &&
                      (it->second.back() == ' ') == (text.back() == ' ');
      if (!ok && ++bad <= 5) std::printf("    %s %s: %s\n", lang, key.c_str(), text.c_str());
    }
  }
  CHECK(bad == 0);
}
