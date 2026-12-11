#include "constants.h"

#include <algorithm>
#include <cstdio>
#include <fstream>
#include <sstream>
#include <string_view>
#include <tuple>
#include <vector>

#include "duel.h"

namespace wxtest {

const char* const kEngineBegin = "-- [엔진 상수] wx_runner --write-constants가 코어 값으로 다시 쓴다. 손으로 고치지 않는다";
const char* const kEngineEnd = "-- [/엔진 상수]";

namespace {

const char* const kHeader =
    "-- WIXOSS 시뮬레이터 스크립트 상수. 코어가 카드 스크립트보다 먼저 읽는다(유프로 constant.lua)\n"
    "-- 오리카 팩은 자기 상수를 script/<팩>_constant.lua에 두고, 카드 스크립트 맨 위에서\n"
    "-- Duel.LoadScript(\"<팩>_constant.lua\")로 읽는다. 오리카 系統·種族·루리그 타입 ID는 1000~32767\n\n";
const char* const kClassBlock =
    "-- [클래스 상수] tools/build_db.py가 tools/classes.json·setcodes.json으로 다시 쓴다. 손으로 고치지 않는다\n"
    "-- [/클래스 상수]\n";

// 묶음 순서. 앞의 것이 먼저 맞는다(EFFECT_TYPE_가 EFFECT_보다 먼저)
const std::vector<std::string_view> kGroups = {"EFFECT_TYPE_", "ABILITY_", "EFFECT_FLAG_", "EFFECT_", "EVENT_",
                                               "LOCATION_", "PHASE_", "STEP_", "TIMING_", "RESET_", "REASON_"};
// 비트 묶음은 16진수로
const std::vector<std::string_view> kHex = {"EFFECT_TYPE_", "ABILITY_", "EFFECT_FLAG_", "LOCATION_", "TIMING_", "RESET_", "REASON_"};

std::string group_of(std::string_view name) {
  for (auto g : kGroups)
    if (name.substr(0, g.size()) == g) return std::string(g);
  return std::string(name.substr(0, name.find('_') + 1));
}

size_t group_rank(const std::string& g) {
  auto it = std::find(kGroups.begin(), kGroups.end(), g);
  return it == kGroups.end() ? kGroups.size() : static_cast<size_t>(it - kGroups.begin());
}

}  // namespace

std::string engine_constants_block() {
  struct Row {
    std::string group, name;
    long long value;
  };
  std::vector<Row> rows;
  for (const auto& [name, value] : wx::script_constants()) rows.push_back({group_of(name), name, value});
  std::sort(rows.begin(), rows.end(), [](const Row& a, const Row& b) {
    return std::make_tuple(group_rank(a.group), a.group, a.value, a.name) < std::make_tuple(group_rank(b.group), b.group, b.value, b.name);
  });
  std::string s = std::string(kEngineBegin) + "\n";
  std::string group;
  for (const Row& r : rows) {
    if (r.group != group) s += "\n-- " + (group = r.group) + "*\n";
    const bool hex = r.value > 0 && std::find(kHex.begin(), kHex.end(), r.group) != kHex.end();
    char v[32];
    std::snprintf(v, sizeof v, hex ? "0x%llX" : "%lld", r.value);
    s += r.name + " = " + v + "\n";
  }
  return s + kEngineEnd + "\n";
}

bool write_constants(const std::string& path) {
  std::string old;
  {
    std::ifstream in(path, std::ios::binary);
    if (in) {
      std::stringstream ss;
      ss << in.rdbuf();
      old = ss.str();
    }
  }
  std::string text;
  const size_t b = old.find(kEngineBegin), e = old.find(kEngineEnd);
  if (b != std::string::npos && e != std::string::npos && e > b) {
    const size_t after = old.find('\n', e);
    text = old.substr(0, b) + engine_constants_block() + (after == std::string::npos ? "" : old.substr(after + 1));
  } else {
    text = std::string(kHeader) + engine_constants_block() + "\n" + kClassBlock;
  }
  if (text == old) return false;
  std::ofstream(path, std::ios::binary) << text;
  return true;
}

}  // namespace wxtest
