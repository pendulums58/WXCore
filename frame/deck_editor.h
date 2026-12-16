#pragma once
// 덱 편집기의 공용 조각(필터 목록, 종류·색 이름, 카드 그림): deck_editor.cpp(PC)와 deck_portrait.cpp(세로 화면)가 같이 쓴다
#include <imgui.h>

#include <bit>
#include <string>

#include "card_db.h"
#include "strings.h"
#include "textures.h"

namespace wxframe {

// 「AI와 대전」 상대 덱(AI_*, 같은 이름의 executor). 편집기 목록에서는 기본으로 숨긴다
inline bool is_ai_deck(const std::string& name) { return name.rfind("AI_", 0) == 0; }

constexpr float kRatio = 88.0f / 63.0f;

// 카드 그림을 세로 칸 a~b에. 가로 그림(키)은 시계 방향으로 90° 돌려 세로로 세운다
inline void card_image(ImDrawList* dl, const Texture& t, ImVec2 a, ImVec2 b) {
  if (t.w <= t.h) {
    dl->AddImage(t.id, a, b);
    return;
  }
  dl->AddImageQuad(t.id, a, ImVec2(b.x, a.y), b, ImVec2(a.x, b.y), ImVec2(0, 1), ImVec2(0, 0), ImVec2(1, 0), ImVec2(1, 1));
}

const char* const kFormats[] = {"diva", "key", "allstar"};
const char* const kFormatLabels[] = {wxstr(1115), wxstr(1114), wxstr(1113)};

struct TypeFilter {
  const char* label;
  uint32_t bits;  // 0 = 전부
};
const TypeFilter kTypeFilters[] = {
    {wxstr(1043), 0},
    {wxstr(1112), wx::TYPE_LRIG},
    {wxstr(1111), wx::TYPE_ASSIST_LRIG},
    {wxstr(1110), wx::TYPE_ARTS},
    {wxstr(1109), wx::TYPE_PIECE},
    {wxstr(1108), wx::TYPE_KEY},
    {wxstr(1107), wx::TYPE_RESONA},
    {wxstr(1106), wx::TYPE_SIGNI},
    {wxstr(1105), wx::TYPE_SPELL},
};

const struct {
  uint8_t bit;
  const char* label;
  ImVec4 col;
} kColors[] = {
    {wx::COLOR_WHITE, wxstr(1104), {0.92f, 0.92f, 0.85f, 1}}, {wx::COLOR_RED, wxstr(1103), {0.95f, 0.35f, 0.35f, 1}},
    {wx::COLOR_BLUE, wxstr(1102), {0.35f, 0.6f, 1.0f, 1}},    {wx::COLOR_GREEN, wxstr(1101), {0.35f, 0.85f, 0.45f, 1}},
    {wx::COLOR_BLACK, wxstr(1100), {0.7f, 0.5f, 0.85f, 1}},
};
constexpr uint8_t kColorMask = 31;
// 검색 필터 전용 비트(MTG 아레나의 무색·다색 버튼처럼)
constexpr int kFilterColorless = 32;
constexpr int kFilterMulti = 64;

// 색 필터. 색은 「하나라도」, 무는 그와 별개로 더하고, 다색을 켜면 2색 이상 + 고른 색을 전부 가진 카드만
inline bool color_match(uint8_t color, int filter) {
  if (!filter) return true;
  const uint8_t picked = filter & kColorMask;
  color &= kColorMask;
  if ((filter & kFilterColorless) && !color) return true;
  if (filter & kFilterMulti) return std::popcount(color) >= 2 && (color & picked) == picked;
  return (color & picked) != 0;
}

// 켜고 끄는 버튼(세로 화면). 켜진 것은 파랗게
inline bool chip(const char* label, bool on) {
  if (on) ImGui::PushStyleColor(ImGuiCol_Button, IM_COL32(60, 120, 220, 255));
  const bool pressed = ImGui::Button(label);
  if (on) ImGui::PopStyleColor();
  return pressed;
}

// 루리그 덱에 들어가는 종류(용어집: ルリグデッキ 「ルリグ・アーツ・レゾナ・キー」, ピース)
inline bool lrig_side(uint32_t type) {
  return type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG | wx::TYPE_ARTS | wx::TYPE_PIECE | wx::TYPE_KEY | wx::TYPE_RESONA |
                 wx::TYPE_RELAY);
}

inline std::string type_label(uint32_t type) {
  for (const auto& t : kTypeFilters)
    if (t.bits && (type & t.bits)) return t.label;
  return "?";
}

inline std::string color_label(uint8_t color) {
  std::string s;
  for (const auto& c : kColors)
    if (color & c.bit) s += c.label;
  return s.empty() ? wxstr(1059) : s;
}

// 덱 포맷 → 검색 포맷(올스타는 모든 카드라 「전부」)
inline int pool_of(const std::string& f);

inline int format_index(const std::string& f) {
  for (int i = 0; i < 3; ++i)
    if (f == kFormats[i]) return i;
  return 2;
}

inline int pool_of(const std::string& f) {
  const int i = format_index(f);
  return std::string(kFormats[i]) == "allstar" ? -1 : i;
}

// 정렬 순서: 루리그 → 어시스트 → 피스 → 아츠 → 키 → 레조나 / 시그니 → 스펠, 그다음 레벨·cid
inline int type_rank(uint32_t type) {
  const uint32_t order[] = {wx::TYPE_LRIG,  wx::TYPE_ASSIST_LRIG, wx::TYPE_PIECE, wx::TYPE_ARTS,
                            wx::TYPE_KEY,   wx::TYPE_RESONA,       wx::TYPE_SIGNI, wx::TYPE_SPELL};
  for (int i = 0; i < 8; ++i)
    if (type & order[i]) return i;
  return 9;
}

}  // namespace wxframe
