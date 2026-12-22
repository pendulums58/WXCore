#include "icon_text.h"

#include <cstring>
#include <filesystem>
#include <optional>
#include <fstream>
#include <sstream>

#include "json.h"

namespace wxframe {

int IconMap::load(const std::vector<std::string>& dirs, const std::string& lang) {
  int n = 0;
  for (const auto& d : dirs) {
    const std::filesystem::path icons = std::filesystem::path(d) / "icons";
    std::ifstream f(icons / "icons.json", std::ios::binary);
    if (!f) continue;
    std::stringstream ss;
    ss << f.rdbuf();
    if (add(ss.str(), icons.string(), true, (std::filesystem::path(d) / "lang" / lang / "icons").string())) ++n;
  }
  return n;
}

bool IconMap::add(const std::string& json, const std::string& icons_dir, bool check_files, const std::string& lang_dir) {
  wxtest::Json j;
  if (!wxtest::parse_json(json, j) || !j.obj()) return false;
  for (const auto& [token, v] : *j.obj()) {
    if (token.empty() || token[0] == '_' || !v.str()) continue;  // "_note" 같은 설명 칸
    std::error_code ec;
    const std::filesystem::path local = std::filesystem::path(lang_dir) / *v.str();
    const std::string path = (!lang_dir.empty() && std::filesystem::exists(local, ec) ? local : std::filesystem::path(icons_dir) / *v.str()).string();
    if (check_files && !std::filesystem::exists(path)) continue;
    map_[token] = path;
  }
  return true;
}

void IconMap::clear() { map_.clear(); }

namespace {
struct Counted {
  std::string image, count;
  size_t end;
};
}  // namespace

// text[i]부터 「《이름×수》」·「《이름수》」(수는 반각·전각 숫자, 반각으로 바꾼다). ×는 영문 x로 써도 된다
template <size_t N>
static std::optional<Counted> counted_at(const std::map<std::string, std::string>& map, const std::string& text, size_t i,
                                         const std::pair<const char*, const char*> (&names)[N]) {
  for (const auto& [name, token] : names) {
    size_t k = i + 3;  // 《
    if (text.compare(k, std::strlen(name), name) != 0) continue;
    k += std::strlen(name);
    if (text.compare(k, 2, "×") == 0) k += 2;
    else if (k < text.size() && text[k] == 'x') ++k;  // 뒤에 수가 없으면 아래에서 거른다
    std::string num;
    while (k < text.size()) {
      if (text[k] >= '0' && text[k] <= '9') num += text[k++];
      else if (text.compare(k, 2, "\xEF\xBC") == 0 && k + 2 < text.size() &&
               static_cast<unsigned char>(text[k + 2]) >= 0x90 && static_cast<unsigned char>(text[k + 2]) <= 0x99) {
        num += static_cast<char>('0' + static_cast<unsigned char>(text[k + 2]) - 0x90);  // ０~９
        k += 3;
      } else break;
    }
    auto icon = map.find(token);
    if (num.empty() || text.compare(k, 3, "》") != 0 || icon == map.end()) return std::nullopt;
    return Counted{icon->second, num, k + 3};
  }
  return std::nullopt;
}

std::vector<IconMap::Segment> IconMap::split(const std::string& text) const {
  std::vector<Segment> out;
  std::string plain;
  size_t i = 0;
  while (i < text.size()) {
    // 《白×0》·《白0》·《コイン×1》(한글 《백×0》·《코인×1》): 색·코인 아이콘 + 수. 매핑에 그 아이콘이 있을 때만
    if (text.compare(i, 3, "《") == 0) {
      static const std::pair<const char*, const char*> kCounted[] = {
          {"白", "《白》"}, {"赤", "《赤》"}, {"青", "《青》"}, {"緑", "《緑》"},
          {"黒", "《黒》"}, {"無", "《無》"}, {"コイン", "《コインアイコン》"},
          {"백", "《백》"}, {"적", "《적》"}, {"청", "《청》"}, {"녹", "《녹》"},  // wxstr 제외: 한국어판 아이콘 코드
          {"흑", "《흑》"}, {"무", "《무》"}, {"코인", "《코인 아이콘》"},           // wxstr 제외
          {"White", "《White》"}, {"Red", "《Red》"}, {"Blue", "《Blue》"}, {"Green", "《Green》"},  // 영어판(tools/icon_codes_en.json)
          {"Black", "《Black》"}, {"Colorless", "《Colorless》"}, {"Coin", "《Coin》"},
      };
      if (auto c = counted_at(map_, text, i, kCounted)) {
        if (!plain.empty()) out.push_back({std::move(plain), {}, {}});
        plain.clear();
        out.push_back({{}, c->image, c->count});
        i = c->end;
        continue;
      }
    }
    const std::string* best = nullptr;
    const std::string* image = nullptr;
    for (const auto& [token, path] : map_)
      if (text.compare(i, token.size(), token) == 0 && (!best || token.size() > best->size())) {
        best = &token;
        image = &path;
      }
    if (!best) {
      plain += text[i++];
      continue;
    }
    if (!plain.empty()) out.push_back({std::move(plain), {}, {}});
    plain.clear();
    out.push_back({{}, *image, {}});
    i += best->size();
  }
  if (!plain.empty()) out.push_back({std::move(plain), {}, {}});
  return out;
}

}  // namespace wxframe
