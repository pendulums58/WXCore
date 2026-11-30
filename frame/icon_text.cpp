#include "icon_text.h"

#include <filesystem>
#include <fstream>
#include <sstream>

#include "json.h"

namespace wxframe {

int IconMap::load(const std::vector<std::string>& dirs) {
  int n = 0;
  for (const auto& d : dirs) {
    const std::filesystem::path icons = std::filesystem::path(d) / "icons";
    std::ifstream f(icons / "icons.json", std::ios::binary);
    if (!f) continue;
    std::stringstream ss;
    ss << f.rdbuf();
    if (add(ss.str(), icons.string())) ++n;
  }
  return n;
}

bool IconMap::add(const std::string& json, const std::string& icons_dir, bool check_files) {
  wxtest::Json j;
  if (!wxtest::parse_json(json, j) || !j.obj()) return false;
  for (const auto& [token, v] : *j.obj()) {
    if (token.empty() || token[0] == '_' || !v.str()) continue;  // "_note" 같은 설명 칸
    const std::string path = (std::filesystem::path(icons_dir) / *v.str()).string();
    if (check_files && !std::filesystem::exists(path)) continue;
    map_[token] = path;
  }
  return true;
}

void IconMap::clear() { map_.clear(); }

std::vector<IconMap::Segment> IconMap::split(const std::string& text) const {
  std::vector<Segment> out;
  std::string plain;
  size_t i = 0;
  while (i < text.size()) {
    // 《白×0》·《無×3》: 색 아이콘 + 「×0」(코스트 수량). 매핑에 「《白》」가 있을 때만
    if (text.compare(i, 3, "《") == 0) {
      static const char* kColors[] = {"白", "赤", "青", "緑", "黒", "無"};
      bool done = false;
      for (const char* c : kColors) {
        const std::string head = std::string("《") + c + "×";  // 《色×
        if (text.compare(i, head.size(), head) != 0) continue;
        const size_t close = text.find("》", i + head.size());  // 》
        auto icon = map_.find(std::string("《") + c + "》");
        if (close == std::string::npos || close - (i + head.size()) > 8 || icon == map_.end()) break;
        if (!plain.empty()) out.push_back({std::move(plain), {}});
        plain.clear();
        out.push_back({{}, icon->second});
        plain = "×" + text.substr(i + head.size(), close - (i + head.size()));
        i = close + 3;
        done = true;
        break;
      }
      if (done) continue;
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
    if (!plain.empty()) out.push_back({std::move(plain), {}});
    plain.clear();
    out.push_back({{}, *image});
    i += best->size();
  }
  if (!plain.empty()) out.push_back({std::move(plain), {}});
  return out;
}

}  // namespace wxframe
