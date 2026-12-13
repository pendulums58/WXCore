#include "theme.h"

#include <algorithm>
#include <cfloat>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <string>

namespace wxframe::theme {

namespace {

// 프리셋: 바탕, 유리판 빛깔, 선, 강조색
const struct {
  uint32_t bg, glass, line, hi;
} kPresets[kColors] = {
    {0x10131A, 0xE2E8F0, 0xDCE4EE, 0xBEDEFF},  // 무색(백회색)
    {0x080F1E, 0x6EA0EB, 0x8CBEFF, 0x46A0FF},  // 청
    {0x15130D, 0xF2EBD0, 0xEEE4C2, 0xFFE38C},  // 백(살짝 노란 흰색)
    {0x1A0B0D, 0xEE9A9A, 0xFFB2B2, 0xFF5A5A},  // 적
    {0x0A160F, 0x8ED6A6, 0xA8EEBE, 0x4CD67A},  // 녹
    {0x110C19, 0xB39AD6, 0xC8B2EC, 0xA474FF},  // 흑(보라빛)
};

int preset_ = 0;

ImVec4 rgb(uint32_t c, float a = 1) {
  return ImVec4(((c >> 16) & 255) / 255.0f, ((c >> 8) & 255) / 255.0f, (c & 255) / 255.0f, a);
}

// a와 b를 t(0=a, 1=b)만큼 섞는다
ImVec4 mix(ImVec4 a, ImVec4 b, float t) {
  return ImVec4(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t, a.w + (b.w - a.w) * t);
}

ImVec4 with_alpha(ImVec4 c, float a) { return ImVec4(c.x, c.y, c.z, a); }

ImVec4 bg_v() { return rgb(kPresets[preset_].bg); }
ImVec4 glass_v() { return rgb(kPresets[preset_].glass); }
ImVec4 line_v() { return rgb(kPresets[preset_].line); }
ImVec4 hi_v() { return rgb(kPresets[preset_].hi); }

// mulberry32
struct Rng {
  uint32_t s;
  float operator()() {
    uint32_t t = s += 0x6D2B79F5u;
    t = (t ^ (t >> 15)) * (t | 1u);
    t ^= t + (t ^ (t >> 7)) * (t | 61u);
    return (t ^ (t >> 14)) / 4294967296.0f;
  }
};

void apply_colors() {
  ImVec4* c = ImGui::GetStyle().Colors;
  const ImVec4 b = bg_v(), g = glass_v(), l = line_v(), h = hi_v();
  // 창 바탕은 어두운 바탕에 백회색(파랑)을 조금 섞은 반투명
  auto over = [&](float t, float a) { return with_alpha(mix(b, g, t), a); };
  c[ImGuiCol_Text] = ImVec4(0.93f, 0.95f, 0.97f, 1);
  c[ImGuiCol_TextDisabled] = ImVec4(0.55f, 0.59f, 0.65f, 1);
  c[ImGuiCol_WindowBg] = over(0.07f, 0.92f);
  c[ImGuiCol_ChildBg] = ImVec4(0, 0, 0, 0);
  c[ImGuiCol_PopupBg] = over(0.10f, 0.97f);
  c[ImGuiCol_Border] = with_alpha(l, 0.32f);
  c[ImGuiCol_BorderShadow] = ImVec4(0, 0, 0, 0);
  c[ImGuiCol_FrameBg] = with_alpha(g, 0.08f);
  c[ImGuiCol_FrameBgHovered] = with_alpha(g, 0.16f);
  c[ImGuiCol_FrameBgActive] = with_alpha(h, 0.28f);
  c[ImGuiCol_TitleBg] = over(0.10f, 1);
  c[ImGuiCol_TitleBgActive] = over(0.18f, 1);
  c[ImGuiCol_TitleBgCollapsed] = over(0.10f, 0.7f);
  c[ImGuiCol_MenuBarBg] = over(0.10f, 1);
  c[ImGuiCol_ScrollbarBg] = ImVec4(0, 0, 0, 0.2f);
  c[ImGuiCol_ScrollbarGrab] = with_alpha(g, 0.22f);
  c[ImGuiCol_ScrollbarGrabHovered] = with_alpha(g, 0.35f);
  c[ImGuiCol_ScrollbarGrabActive] = with_alpha(h, 0.6f);
  c[ImGuiCol_CheckMark] = h;
  c[ImGuiCol_SliderGrab] = with_alpha(l, 0.75f);
  c[ImGuiCol_SliderGrabActive] = h;
  c[ImGuiCol_Button] = with_alpha(g, 0.10f);
  c[ImGuiCol_ButtonHovered] = with_alpha(h, 0.28f);
  c[ImGuiCol_ButtonActive] = with_alpha(h, 0.48f);
  c[ImGuiCol_Header] = with_alpha(g, 0.10f);
  c[ImGuiCol_HeaderHovered] = with_alpha(g, 0.18f);
  c[ImGuiCol_HeaderActive] = with_alpha(h, 0.35f);
  c[ImGuiCol_Separator] = with_alpha(l, 0.22f);
  c[ImGuiCol_SeparatorHovered] = with_alpha(h, 0.7f);
  c[ImGuiCol_SeparatorActive] = h;
  c[ImGuiCol_ResizeGrip] = with_alpha(g, 0.15f);
  c[ImGuiCol_ResizeGripHovered] = with_alpha(h, 0.5f);
  c[ImGuiCol_ResizeGripActive] = h;
  c[ImGuiCol_Tab] = with_alpha(g, 0.05f);
  c[ImGuiCol_TabHovered] = with_alpha(g, 0.20f);
  c[ImGuiCol_TabSelected] = with_alpha(g, 0.15f);
  c[ImGuiCol_TabSelectedOverline] = h;
  c[ImGuiCol_TabDimmed] = with_alpha(g, 0.04f);
  c[ImGuiCol_TabDimmedSelected] = with_alpha(g, 0.11f);
  c[ImGuiCol_TabDimmedSelectedOverline] = with_alpha(h, 0.5f);
  c[ImGuiCol_PlotHistogram] = h;
  c[ImGuiCol_PlotHistogramHovered] = l;
  c[ImGuiCol_TableHeaderBg] = with_alpha(g, 0.12f);
  c[ImGuiCol_TableBorderStrong] = with_alpha(l, 0.3f);
  c[ImGuiCol_TableBorderLight] = with_alpha(l, 0.12f);
  c[ImGuiCol_TableRowBgAlt] = with_alpha(g, 0.04f);
  c[ImGuiCol_TextSelectedBg] = with_alpha(h, 0.35f);
  c[ImGuiCol_DragDropTarget] = h;
  c[ImGuiCol_NavCursor] = h;
}

}  // namespace

int accent() { return preset_; }

void set_accent(int preset) {
  preset_ = std::clamp(preset, 0, kColors - 1);
  apply_colors();
}

void init_style() {
  ImGuiStyle& s = ImGui::GetStyle();
  // 각진 디지털 느낌(둥근 모서리는 거의 없이)
  s.WindowRounding = 2;
  s.ChildRounding = 0;
  s.FrameRounding = 1;
  s.PopupRounding = 1;
  s.ScrollbarRounding = 1;
  s.GrabRounding = 1;
  s.TabRounding = 0;
  s.WindowBorderSize = 1;
  s.FrameBorderSize = 0;
  s.TabBorderSize = 0;
  s.TabBarOverlineSize = 2;
  s.SeparatorTextBorderSize = 1;
  apply_colors();
}

ImU32 bg(float a) { return ImGui::GetColorU32(with_alpha(bg_v(), a)); }
ImU32 glass(float a) { return ImGui::GetColorU32(with_alpha(glass_v(), a)); }
ImU32 line(float a) { return ImGui::GetColorU32(with_alpha(line_v(), a)); }
ImU32 hi(float a) { return ImGui::GetColorU32(with_alpha(hi_v(), a)); }
ImU32 swatch(int preset) {
  const int p = std::clamp(preset, 0, kColors - 1);
  return ImGui::GetColorU32(p == 0 ? rgb(kPresets[p].glass) : rgb(kPresets[p].hi));
}

float unit() { return ImGui::GetFontSize() / 17.0f; }

// 격자에 붙은 짧은 선(40%는 45도로 한 번 꺾인다), 끝에 작은 원, 시작점에 빛나는 노드 점
void circuit(ImDrawList* dl, ImVec2 a, ImVec2 b, unsigned seed, float alpha) {
  const float u = unit();
  const float w = b.x - a.x, h = b.y - a.y;
  if (w <= 0 || h <= 0 || alpha <= 0) return;
  Rng rand{seed};
  const float grid = 6 * u;
  auto snap = [&](float v, float o) { return o + std::round((v - o) / grid) * grid; };
  const int n = std::clamp(static_cast<int>(w * h / (1400 * u * u)), 3, 500);
  const ImU32 col = line(0.20f * alpha), node = hi(0.85f * alpha), halo = hi(0.14f * alpha);
  const float thick = 1.0f * u;
  for (int i = 0; i < n; ++i) {
    const float x = snap(a.x + rand() * w, a.x), y = snap(a.y + rand() * h, a.y);
    const float len = (16 + rand() * 60) * u;
    const float sign = rand() < 0.5f ? -1.0f : 1.0f;
    const bool vertical = rand() < 0.5f;
    ImVec2 pts[4] = {ImVec2(x, y)};
    int np = 1;
    const ImVec2 e = vertical ? ImVec2(x, y + sign * len) : ImVec2(x + sign * len, y);
    pts[np++] = e;
    if (rand() < 0.4f) {
      const float j = (rand() < 0.5f ? -1 : 1) * (6 + rand() * 10) * u;
      const ImVec2 k = vertical ? ImVec2(e.x + j, e.y + sign * std::fabs(j)) : ImVec2(e.x + sign * std::fabs(j), e.y + j);
      pts[np++] = k;
      const float tail = (8 + rand() * 30) * u;
      pts[np++] = vertical ? ImVec2(k.x, k.y + sign * tail) : ImVec2(k.x + sign * tail, k.y);
    }
    dl->AddPolyline(pts, np, col, ImDrawFlags_None, thick);
    if (rand() < 0.5f) dl->AddCircle(pts[np - 1], 2.2f * u, col, 10, thick);
    if (rand() < 0.18f) {
      dl->AddCircleFilled(pts[0], 4.5f * u, halo, 12);
      dl->AddCircleFilled(pts[0], 1.4f * u, node, 8);
    }
  }
}

void chamfer(ImDrawList* dl, ImVec2 a, ImVec2 b, float cut, ImU32 fill, ImU32 border, float thick) {
  const ImVec2 pts[6] = {ImVec2(a.x + cut, a.y), ImVec2(b.x, a.y), ImVec2(b.x, b.y - cut),
                         ImVec2(b.x - cut, b.y), ImVec2(a.x, b.y), ImVec2(a.x, a.y + cut)};
  if (fill & IM_COL32_A_MASK) dl->AddConvexPolyFilled(pts, 6, fill);
  if (border & IM_COL32_A_MASK) dl->AddPolyline(pts, 6, border, ImDrawFlags_Closed, thick * unit());
}

void panel(ImDrawList* dl, ImVec2 a, ImVec2 b, unsigned seed, float circuit_alpha) {
  const float u = unit(), cut = 14 * u;
  // 바탕을 한 번 어둡게 깐 뒤 백회색 유리(뒤 그림이 비친다)
  chamfer(dl, a, b, cut, bg(0.72f), 0);
  chamfer(dl, a, b, cut, glass(0.09f), 0);
  if (circuit_alpha > 0) {
    dl->PushClipRect(a, b, true);
    circuit(dl, a, b, seed, circuit_alpha);
    dl->PopClipRect();
  }
  chamfer(dl, a, b, cut, 0, line(0.55f), 1);
  chamfer(dl, ImVec2(a.x + 4 * u, a.y + 4 * u), ImVec2(b.x - 4 * u, b.y - 4 * u), cut - 2 * u, 0, line(0.12f), 1);
  // 깎은 모서리를 따라 강조색 짧은 선, 나머지 두 모서리에 괄호
  const float k = 2 * u, L = 12 * u;
  const ImU32 c = hi(0.9f);
  dl->AddLine(ImVec2(a.x, a.y + cut), ImVec2(a.x + cut, a.y), c, k);
  dl->AddLine(ImVec2(b.x, b.y - cut), ImVec2(b.x - cut, b.y), c, k);
  dl->AddLine(ImVec2(b.x - L, a.y), ImVec2(b.x, a.y), c, k);
  dl->AddLine(ImVec2(b.x, a.y), ImVec2(b.x, a.y + L), c, k);
  dl->AddLine(ImVec2(a.x, b.y - L), ImVec2(a.x, b.y), c, k);
  dl->AddLine(ImVec2(a.x, b.y), ImVec2(a.x + L, b.y), c, k);
}

void brackets(ImDrawList* dl, ImVec2 a, ImVec2 b) {
  const float u = unit(), o = 3 * u, L = 12 * u, k = 2 * u;
  dl->AddRect(ImVec2(a.x - u, a.y - u), ImVec2(b.x + u, b.y + u), line(0.35f), 0, 0, u);
  const ImVec2 A(a.x - o, a.y - o), B(b.x + o, b.y + o);
  const ImU32 c = hi(0.9f);
  dl->AddLine(A, ImVec2(A.x + L, A.y), c, k);
  dl->AddLine(A, ImVec2(A.x, A.y + L), c, k);
  dl->AddLine(ImVec2(B.x, A.y), ImVec2(B.x - L, A.y), c, k);
  dl->AddLine(ImVec2(B.x, A.y), ImVec2(B.x, A.y + L), c, k);
  dl->AddLine(ImVec2(A.x, B.y), ImVec2(A.x + L, B.y), c, k);
  dl->AddLine(ImVec2(A.x, B.y), ImVec2(A.x, B.y - L), c, k);
  dl->AddLine(B, ImVec2(B.x - L, B.y), c, k);
  dl->AddLine(B, ImVec2(B.x, B.y - L), c, k);
}

void title_strip(ImDrawList* dl, ImVec2 a, ImVec2 b) {
  const float u = unit();
  dl->AddRectFilled(a, b, glass(0.10f));
  dl->AddRectFilled(a, ImVec2(a.x + 3 * u, b.y), hi(0.95f));
  // 아래 선: 오른쪽 끝에서 45도로 꺾여 노드 점으로 끝난다(회로 끝)
  const float y = b.y + 0.5f * u, k = 6 * u;
  const ImVec2 pts[3] = {ImVec2(a.x, y), ImVec2(b.x - k - 4 * u, y), ImVec2(b.x - 4 * u, y - k)};
  dl->AddPolyline(pts, 3, line(0.5f), ImDrawFlags_None, u);
  dl->AddCircleFilled(pts[2], 2.2f * u, hi(), 10);
}

void bold_text(ImDrawList* dl, ImVec2 pos, float size, ImU32 col, const char* text) {
  ImFont* f = ImGui::GetFont();
  dl->AddText(f, size, pos, col, text);
  dl->AddText(f, size, ImVec2(pos.x + std::max(0.6f, size / 28), pos.y), col, text);
}

void glow_text(ImDrawList* dl, ImVec2 pos, float size, ImU32 col, const char* text, float wrap) {
  ImFont* f = ImGui::GetFont();
  const float t = 1.6f * unit();
  static const float kDirs[8][2] = {{-1, 0}, {1, 0}, {0, -1}, {0, 1}, {-0.7f, -0.7f}, {0.7f, -0.7f}, {-0.7f, 0.7f}, {0.7f, 0.7f}};
  const ImU32 g = hi(0.13f);
  for (const auto& d : kDirs) dl->AddText(f, size, ImVec2(pos.x + d[0] * t, pos.y + d[1] * t), g, text, nullptr, wrap);
  dl->AddText(f, size, pos, col, text, nullptr, wrap);
  dl->AddText(f, size, ImVec2(pos.x + 0.6f, pos.y), col, text, nullptr, wrap);
}

namespace {

void tag_size(const char* text, float& h, float& size, float& pad, float& w) {
  const float u = unit(), fs = ImGui::GetFontSize();
  if (h <= 0) h = fs + 4 * u;
  size = std::min(fs * 0.85f, h * 0.8f);
  pad = 7 * u;
  w = ImGui::GetFont()->CalcTextSizeA(size, FLT_MAX, 0, text).x + 1 + pad * 2;
}

}  // namespace

float tag_width(const char* text, float h) {
  float size, pad, w;
  tag_size(text, h, size, pad, w);
  return w;
}

float tag(ImDrawList* dl, ImVec2 p, const char* text, float h) {
  float size, pad, w;
  tag_size(text, h, size, pad, w);
  chamfer(dl, p, ImVec2(p.x + w, p.y + h), h * 0.3f, hi(0.88f), 0);
  bold_text(dl, ImVec2(p.x + pad, p.y + (h - size) / 2), size, bg(), text);
  return w;
}

namespace {

void badge_text(ImDrawList* dl, ImVec2 c, float size, const char* text, ImU32 col) {
  const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(size, FLT_MAX, 0, text);
  bold_text(dl, ImVec2(c.x - ts.x / 2, c.y - ts.y / 2), size, col, text);
}

}  // namespace

void hex_badge(ImDrawList* dl, ImVec2 c, float r, const char* text, ImU32 text_col) {
  const float hx = r * 0.9f, hy = r;
  const ImVec2 pts[6] = {ImVec2(c.x, c.y - hy),          ImVec2(c.x + hx, c.y - hy / 2), ImVec2(c.x + hx, c.y + hy / 2),
                         ImVec2(c.x, c.y + hy),          ImVec2(c.x - hx, c.y + hy / 2), ImVec2(c.x - hx, c.y - hy / 2)};
  dl->AddConvexPolyFilled(pts, 6, bg(0.9f));
  dl->AddConvexPolyFilled(pts, 6, glass(0.10f));
  dl->AddPolyline(pts, 6, line(0.8f), ImDrawFlags_Closed, 1.3f * unit());
  badge_text(dl, c, r * 1.05f, text, text_col);
}

void circle_badge(ImDrawList* dl, ImVec2 c, float r, const char* text, ImU32 text_col) {
  dl->AddCircleFilled(c, r, bg(0.9f), 24);
  dl->AddCircleFilled(c, r, glass(0.10f), 24);
  dl->AddCircle(c, r, line(0.8f), 24, 1.3f * unit());
  badge_text(dl, c, r, text, text_col);
}

bool plate_button(const char* label, ImVec2 size) {
  const bool pressed = ImGui::InvisibleButton(label, size);
  const bool hovered = ImGui::IsItemHovered(), held = ImGui::IsItemActive();
  const ImVec2 a = ImGui::GetItemRectMin(), b = ImGui::GetItemRectMax();
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const float u = unit(), cut = size.y * 0.3f, mid = (a.y + b.y) / 2;
  if (hovered) chamfer(dl, ImVec2(a.x - 2 * u, a.y - 2 * u), ImVec2(b.x + 2 * u, b.y + 2 * u), cut + u, 0, hi(0.22f), 3);
  chamfer(dl, a, b, cut, held ? hi(0.40f) : hovered ? hi(0.18f) : glass(0.08f), hovered ? hi(0.95f) : line(0.35f), 1);
  if (hovered) {
    // 왼쪽 강조 막대 + 오른쪽 끝 노드
    dl->AddRectFilled(ImVec2(a.x + 6 * u, mid - size.y * 0.22f), ImVec2(a.x + 9 * u, mid + size.y * 0.22f), hi());
    dl->AddLine(ImVec2(b.x - 18 * u, mid), ImVec2(b.x - 8 * u, mid), hi(0.8f), u);
    dl->AddCircleFilled(ImVec2(b.x - 8 * u, mid), 2 * u, hi(), 10);
  }
  const char* end = std::strstr(label, "##");
  if (!end) end = label + std::strlen(label);
  const ImVec2 ts = ImGui::CalcTextSize(label, end);
  const float fs = ImGui::GetFontSize();
  const std::string text(label, end);
  bold_text(dl, ImVec2(a.x + (size.x - ts.x) / 2, mid - fs / 2), fs, hovered ? IM_COL32_WHITE : IM_COL32(225, 230, 238, 255),
            text.c_str());
  return pressed;
}

namespace {
ImDrawList* box_dl = nullptr;
float box_l = 0, box_r = 0;
Box box_style = Box::Glass;
}  // namespace

void begin_box(Box style) {
  box_dl = ImGui::GetWindowDrawList();
  box_style = style;
  box_l = ImGui::GetCursorScreenPos().x;
  box_r = box_l + ImGui::GetContentRegionAvail().x;
  box_dl->ChannelsSplit(2);
  box_dl->ChannelsSetCurrent(1);
  ImGui::Dummy(ImVec2(0, 2 * unit()));
  ImGui::Indent(8 * unit());
  ImGui::BeginGroup();
}

void end_box() {
  ImGui::EndGroup();
  const ImVec2 a = ImGui::GetItemRectMin(), b = ImGui::GetItemRectMax();
  const float u = unit();
  ImGui::Unindent(8 * u);
  ImGui::Dummy(ImVec2(0, 2 * u));
  box_dl->ChannelsSetCurrent(0);
  // 유리 박스 + 왼쪽 강조 선
  const ImVec2 ba(box_l, a.y - 5 * u), bb(box_r, b.y + 5 * u);
  if (box_style == Box::Dark) {
    chamfer(box_dl, ba, bb, 6 * u, IM_COL32(4, 5, 8, 235), line(0.22f), 1);
  } else {
    if (box_style == Box::Solid) chamfer(box_dl, ba, bb, 6 * u, bg(0.88f), 0);
    chamfer(box_dl, ba, bb, 6 * u, glass(0.06f), line(0.18f), 1);
  }
  box_dl->AddLine(ImVec2(ba.x + u, ba.y + 7 * u), ImVec2(ba.x + u, bb.y - 2 * u), hi(0.8f), 2 * u);
  box_dl->ChannelsMerge();
  box_dl = nullptr;
}

}  // namespace wxframe::theme
