#include "strings.h"

#include <cctype>
#include <cstdlib>
#include <fstream>
#include <map>
#include <mutex>
#include <sstream>
#include <string>
#include <vector>

#include "card_db.h"
#include "json.h"

namespace {

struct Table {
  std::map<int, std::string> system, retry;
};

// 표시 언어: config/settings.json의 "language"(설정 「화면」, 다시 켜면 적용). wxstr은 정적 초기화에서도 불려 App보다 먼저 직접 읽는다
std::string& language() {
  static std::string lang = [] {
    std::ifstream f(wxtest::data_dir() + "/config/settings.json", std::ios::binary);
    std::stringstream ss;
    ss << f.rdbuf();
    wxtest::Json j;
    if (wxtest::parse_json(ss.str(), j) && j.obj())
      if (const wxtest::Json* v = j.get("language"); v && v->str() && (*v->str() == "ja" || *v->str() == "en")) return *v->str();
    return std::string("ko");
  }();
  return lang;
}

// C 이스케이프를 푼다(소스의 문자열 리터럴을 그대로 옮겨 적은 문장)
std::string unescape(const std::string& s) {
  std::string out;
  for (size_t i = 0; i < s.size(); ++i) {
    if (s[i] != '\\' || i + 1 == s.size()) {
      out += s[i];
      continue;
    }
    const char c = s[++i];
    switch (c) {
      case 'n': out += '\n'; break;
      case 't': out += '\t'; break;
      case 'r': out += '\r'; break;
      case '0': out += '\0'; break;
      case 'x': {
        size_t j = i + 1;
        while (j < s.size() && std::isxdigit(static_cast<unsigned char>(s[j]))) ++j;
        out += static_cast<char>(std::strtoul(s.substr(i + 1, j - i - 1).c_str(), nullptr, 16));
        i = j - 1;
        break;
      }
      default: out += c;  // \" \\ \'
    }
  }
  return out;
}

void read_file(const std::string& path, Table& t) {
  std::ifstream f(path, std::ios::binary);
  std::string line;
  for (bool first = true; std::getline(f, line); first = false) {
    if (!line.empty() && line.back() == '\r') line.pop_back();
    if (first && line.rfind("\xEF\xBB\xBF", 0) == 0) line.erase(0, 3);
    const size_t a = line.find(' '), b = a == std::string::npos ? a : line.find(' ', a + 1);
    if (line.empty() || line[0] != '!' || b == std::string::npos) continue;
    const std::string tag = line.substr(0, a);
    auto* map = tag == "!system" ? &t.system : tag == "!retry" ? &t.retry : nullptr;
    if (!map) continue;
    char* end = nullptr;
    const long id = std::strtol(line.substr(a + 1, b - a - 1).c_str(), &end, 10);
    if (!end || *end) continue;
    map->emplace(static_cast<int>(id), unescape(line.substr(b + 1)));  // 먼저 읽은 것이 이긴다
  }
}

const Table& table() {
  static Table t;
  static std::once_flag once;
  std::call_once(once, [] {
    std::vector<std::string> langs{language()};
    for (const char* l : {"ko", "ja"})
      if (langs[0] != l) langs.push_back(l);
    for (const auto& lang : langs)
      for (const auto& dir : wxtest::data_dirs()) read_file(dir + "/lang/" + lang + "/strings.conf", t);
  });
  return t;
}

}  // namespace

const char* wxstr(int id) {
  const auto& m = table().system;
  if (auto it = m.find(id); it != m.end()) return it->second.c_str();
  static std::mutex mu;
  static std::map<int, std::string> missing;
  std::lock_guard<std::mutex> lock(mu);
  auto& s = missing[id];
  if (s.empty()) s = "#" + std::to_string(id);
  return s.c_str();
}

std::string wxstr_n(int id, long long n) {
  std::string s = wxstr(id);
  if (const size_t at = s.find("%d"); at != std::string::npos) s.replace(at, 2, std::to_string(n));
  return s;
}

std::string wxretry(int code, int arg) {
  const auto& m = table().retry;
  auto it = m.find(code);
  std::string s = it != m.end() ? it->second : "#" + std::to_string(code);
  if (const size_t at = s.find("%d"); at != std::string::npos) s.replace(at, 2, std::to_string(arg));
  return s;
}

const std::string& wxstr_language() { return language(); }

std::string wxstr_all_text() {
  std::string out;
  for (const auto* m : {&table().system, &table().retry})
    for (const auto& [id, s] : *m) out += s;
  std::erase(out, '\0');  // 콤보 구분자(1437). 글꼴 범위 목록은 0에서 끝나서 넣으면 글자가 모두 빠진다
  return out;
}
