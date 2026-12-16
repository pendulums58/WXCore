// 세로 화면(폰)의 덱 편집기. 덱 읽기·저장·검사·검색·필터는 deck_editor.cpp의 것을 그대로 쓰고 배치와 조작만 다르다.
//   두 화면을 오간다(덱과 검색을 한 화면에 반씩 넣으니 둘 다 좁았다, 사용자 결정 2026-12-16)
//   「카드 찾기」: 검색, 덱의 클래스·종류 버튼, 결과 그림 위의 -·+, 아래에 덱 요약 줄
//   「덱」: 루리그 덱·메인 덱(같은 카드는 한 장으로 묶어 ×N), 레벨별 장수, 검사 결과
// 카드를 누르면 카드 창(전문, 장수, 판본, 시작 루리그)
#include <imgui.h>
#include <imgui_internal.h>

#include <algorithm>
#include <cfloat>
#include <cmath>
#include <map>

#include "deck_editor.h"
#include "theme.h"
#include "view.h"

namespace wxframe {

namespace {

constexpr float kGap = 10;  // 길이는 폭 1080 기준

void count_badge(ImDrawList* dl, ImVec2 b, float w, int n) {
  const std::string s = "×" + std::to_string(n);
  const float fs = std::max(ImGui::GetFontSize() * 0.95f, w * 0.2f);
  const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, s.c_str());
  const ImVec2 a(b.x - ts.x - fs * 0.5f, b.y - ts.y - fs * 0.2f);
  dl->AddRectFilled(a, b, IM_COL32(0, 0, 0, 215), fs * 0.3f);
  dl->AddText(ImGui::GetFont(), fs, ImVec2(a.x + fs * 0.25f, a.y + fs * 0.1f), IM_COL32_WHITE, s.c_str());
}

}  // namespace

void App::ed_tile(wx::Cid cid, int print, int count, ImVec2 a, float w, bool stepper) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const float h = w * kRatio;
  const ImVec2 b(a.x + w, a.y + h);
  const wxtest::CardEntry* e = db_.entry(cid);
  if (const Texture& t = tex_.card(cid, print); t.id) {
    card_image(dl, t, a, b);
  } else {
    dl->AddRectFilled(a, b, IM_COL32(60, 66, 84, 255));
    if (e) dl->AddText(ImGui::GetFont(), ImGui::GetFontSize() * 0.7f, ImVec2(a.x + 3, a.y + 3), IM_COL32_WHITE, e->name.c_str(), nullptr, w - 6);
  }
  ImGui::PushID(static_cast<int>(cid));
  if (stepper) {  // 그림보다 먼저 놓아야 -·+가 눌린다. 누르는 자리는 보이는 것보다 넓게
    const float sh = w * 0.4f, side = w * 0.39f;
    auto key = [&](const char* id, ImVec2 at, ImVec2 size) {
      ImGui::SetCursorScreenPos(at);
      const bool pressed = ImGui::InvisibleButton(id, size);
      return std::make_pair(pressed, ImGui::IsItemActive());
    };
    auto sign = [&](ImVec2 c, bool plus) {
      const float r = w * 0.075f, t = w * 0.028f;
      dl->AddRectFilled(ImVec2(c.x - r, c.y - t / 2), ImVec2(c.x + r, c.y + t / 2), IM_COL32_WHITE);
      if (plus) dl->AddRectFilled(ImVec2(c.x - t / 2, c.y - r), ImVec2(c.x + t / 2, c.y + r), IM_COL32_WHITE);
    };
    const ImU32 green = IM_COL32(40, 150, 80, 240), green_on = IM_COL32(90, 210, 130, 255);
    const bool bar = count > 0 || ed_.touched.count(cid);
    const auto [add, add_on] = bar ? key("add", ImVec2(b.x - side, b.y - sh), ImVec2(side, sh))
                                   : key("add", ImVec2(b.x - w * 0.5f, b.y - w * 0.5f), ImVec2(w * 0.5f, w * 0.5f));
    if (bar) {
      const auto [sub, sub_on] = key("sub", ImVec2(a.x, b.y - sh), ImVec2(side, sh));
      const float round = w * 0.06f;
      dl->AddRectFilled(ImVec2(a.x, b.y - sh), b, IM_COL32(10, 14, 24, 235), round);
      if (sub_on && count > 0) dl->AddRectFilled(ImVec2(a.x, b.y - sh), ImVec2(a.x + side, b.y), IM_COL32(90, 60, 60, 255), round);
      dl->AddRectFilled(ImVec2(b.x - side, b.y - sh), b, add_on ? green_on : green, round);
      dl->AddRect(ImVec2(a.x, b.y - sh), b, IM_COL32(84, 94, 124, 255), round, 0, 2.0f);
      sign(ImVec2(a.x + side / 2, b.y - sh / 2), false);
      sign(ImVec2(b.x - side / 2, b.y - sh / 2), true);
      const std::string n = std::to_string(count);
      const float fs = ImGui::GetFontSize() * 1.15f;
      const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, n.c_str());
      dl->AddText(ImGui::GetFont(), fs, ImVec2((a.x + b.x - ts.x) / 2, b.y - (sh + ts.y) / 2), IM_COL32_WHITE, n.c_str());
      if (sub && count > 0) ed_remove_one(cid);
    } else {
      const float r = w * 0.18f;
      const ImVec2 c(b.x - r * 1.15f, b.y - r * 1.15f);
      dl->AddCircleFilled(c, r, add_on ? green_on : green);
      sign(c, true);
    }
    if (add) {
      const auto& cards = lrig_side(e ? e->type : 0) ? ed_.deck.lrig : ed_.deck.main;
      const auto& idx = lrig_side(e ? e->type : 0) ? ed_.deck.lrig_idx : ed_.deck.main_idx;
      const auto it = std::find(cards.begin(), cards.end(), cid);  // 덱에 있는 것과 같은 판본으로
      const size_t k = static_cast<size_t>(it - cards.begin());
      ed_add(cid, it != cards.end() && k < idx.size() ? idx[k] : 1);
      ed_.touched.insert(cid);
      std::erase(ed_.recent, cid);
      ed_.recent.push_back(cid);
    }
  }
  ImGui::SetCursorScreenPos(a);
  if (ImGui::InvisibleButton("card", ImVec2(w, h))) {
    ed_.card = cid;
    ed_.card_print = print;
  }
  ImGui::PopID();
  ed_badge(dl, a, h, cid);
  if (count > 0 && !stepper) count_badge(dl, b, w, count);
}

void App::ed_tiles(bool lrig, int per_row) {
  struct Group {
    wx::Cid cid;
    int print, n;
  };
  std::vector<Group> groups;
  const auto& cards = lrig ? ed_.deck.lrig : ed_.deck.main;
  for (size_t i = 0; i < cards.size(); ++i) {
    auto g = std::find_if(groups.begin(), groups.end(), [&](const Group& x) { return x.cid == cards[i]; });
    if (g != groups.end()) ++g->n;
    else groups.push_back({cards[i], ed_.deck.print_of(lrig, i), 1});
  }
  const float pad = 6, w = std::floor((ImGui::GetContentRegionAvail().x - pad * static_cast<float>(per_row - 1)) / static_cast<float>(per_row));
  const ImVec2 o = ImGui::GetCursorScreenPos();
  ImDrawList* dl = ImGui::GetWindowDrawList();
  for (int i = 0; i < static_cast<int>(groups.size()); ++i) {
    const Group& g = groups[i];
    const ImVec2 a(o.x + static_cast<float>(i % per_row) * (w + pad), o.y + static_cast<float>(i / per_row) * (w * kRatio + pad));
    ed_tile(g.cid, g.print, lrig && g.n == 1 ? 0 : g.n, a, w, false);
    const bool center = lrig && g.cid == ed_.deck.start_center;
    const bool assist = lrig && std::count(ed_.deck.start_assists.begin(), ed_.deck.start_assists.end(), g.cid) > 0;
    if (center || assist) {
      const ImVec2 b(a.x + w, a.y + w * kRatio);
      const char* tag = center ? wxstr(1076) : wxstr(1075);
      const float fs = ImGui::GetFontSize() * 0.7f, tw = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, tag).x;
      dl->AddRect(a, b, center ? IM_COL32(255, 200, 60, 255) : IM_COL32(120, 200, 255, 255), 0, 0, 3.0f);
      dl->AddRectFilled(ImVec2(a.x, b.y - fs * 1.3f), ImVec2(a.x + tw + fs * 0.5f, b.y), IM_COL32(0, 0, 0, 200));
      dl->AddText(ImGui::GetFont(), fs, ImVec2(a.x + fs * 0.25f, b.y - fs * 1.15f), IM_COL32_WHITE, tag);
    }
  }
  const int rows = std::max(1, (static_cast<int>(groups.size()) + per_row - 1) / per_row);
  ImGui::SetCursorScreenPos(o);
  ImGui::Dummy(ImVec2(1, static_cast<float>(rows) * (w * kRatio + pad)));
}

std::vector<uint32_t> App::ed_lrig_types() {
  std::vector<uint32_t> out;
  for (wx::Cid c : ed_.deck.lrig)
    if (const wxtest::CardEntry* e = db_.entry(c); e && (e->type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG)))
      out.insert(out.end(), e->lrig_types.begin(), e->lrig_types.end());
  std::sort(out.begin(), out.end());
  out.erase(std::unique(out.begin(), out.end()), out.end());
  return out;
}

void App::ed_remove_one(wx::Cid cid) {
  const wxtest::CardEntry* e = db_.entry(cid);
  const bool lrig = e && lrig_side(e->type);
  const auto& cards = lrig ? ed_.deck.lrig : ed_.deck.main;
  for (size_t i = cards.size(); i-- > 0;)
    if (cards[i] == cid) {
      ed_remove(lrig, i);
      ed_.touched.insert(cid);
      return;
    }
}

void App::ed_find_tab(float w, float h) {
  const float U = w / 1080, g = kGap * U, bar = 176 * U, bottom = ImGui::GetCursorScreenPos().y + h;
  const ImVec4 on_col = ImGui::ColorConvertU32ToFloat4(IM_COL32(60, 120, 220, 255));
  // 덱의 루리그가 바뀌면 맞는 카드도 바뀐다
  if (ed_.fit && ed_.limit < 0 && ed_lrig_types() != ed_.fit_types) ed_refresh_results();
  bool changed = false;  // 조건을 바꿨다: 결과를 맨 위부터
  auto refresh = [&] {
    if (!ed_.results_dirty) return;
    ed_refresh_results();
    ed_.touched.clear();
    changed = true;
  };

  // 검색창과 필터
  const float fw = 250 * U;
  ImGui::BeginChild("query", ImVec2(w - 2 * g - fw - g, ImGui::GetFrameHeight()), 0, ImGuiWindowFlags_NoScrollbar);
  ed_query_box();
  ImGui::EndChild();
  ImGui::SameLine(0, g);
  {
    const int n = ed_detail_count() + (ed_.colors != 0);
    char label[64];
    std::snprintf(label, sizeof label, wxstr(1657), n);
    if (n) ImGui::PushStyleColor(ImGuiCol_Button, on_col);
    if (ImGui::Button((std::string(label) + "###filter").c_str(), ImVec2(fw, 0))) ImGui::OpenPopup("filters");
    if (n) ImGui::PopStyleColor();
  }
  const ImVec2 ds = ImGui::GetIO().DisplaySize;
  ImGui::SetNextWindowPos(ImVec2(ds.x / 2, safe_top_ + 100 * U), ImGuiCond_Always, ImVec2(0.5f, 0));
  ImGui::SetNextWindowSize(ImVec2(ds.x * 0.97f, 0));
  if (ImGui::BeginPopup("filters")) {
    ed_filters();
    if (ImGui::Checkbox(wxstr(1664), &ed_.fit)) ed_.results_dirty = true;
    if (ImGui::Button(wxstr(1388), ImVec2(-1, 0))) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  }

  // 한 줄로 두고 옆으로 민다: 덱에 있는 시그니의 클래스(많은 것부터), 종류(많이 쓰는 것부터)
  ImGui::BeginChild("chips", ImVec2(w - 2 * g, ImGui::GetFrameHeight()), 0, ImGuiWindowFlags_HorizontalScrollbar | ImGuiWindowFlags_NoScrollbar);
  bool first = true;
  auto chip = [&](const std::string& label, bool on) {
    if (!first) ImGui::SameLine();
    first = false;
    if (on) ImGui::PushStyleColor(ImGuiCol_Button, on_col);
    const bool pressed = ImGui::Button(label.c_str());
    if (on) ImGui::PopStyleColor();
    return pressed;
  };
  std::map<std::string, int> classes;
  for (wx::Cid c : ed_.deck.main)
    if (const wxtest::CardEntry* e = db_.entry(c))
      for (const auto& n : e->signi_classes) ++classes[n];
  if (!ed_.signi_class.empty()) classes[ed_.signi_class] += 1000;  // 고른 것은 덱에 없어도 맨 앞에
  std::vector<std::pair<int, std::string>> top;
  for (const auto& [n, k] : classes) top.emplace_back(-k, n);
  std::sort(top.begin(), top.end());
  if (top.size() > 5) top.resize(5);
  for (const auto& [k, n] : top) {
    const bool on = n == ed_.signi_class;
    // 「정무：유구」는 뒤만
    size_t at = n.rfind("：");
    at = at != std::string::npos ? at + 3 : n.rfind(':') != std::string::npos ? n.rfind(':') + 1 : 0;
    while (at < n.size() && n[at] == ' ') ++at;
    if (chip("<" + n.substr(at) + ">" + (on ? " ×" : "") + "##" + n, on)) {
      ed_.signi_class = on ? std::string() : n;
      ed_.results_dirty = true;
    }
  }
  for (const int i : {7, 8, 1, 3, 2, 4, 5, 6})  // kTypeFilters의 번호: 시그니·스펠·루리그·아츠·어시스트·피스·키·레조나
    if (chip(kTypeFilters[i].label, ed_.type == i)) {
      ed_.type = ed_.type == i ? 0 : i;
      ed_.results_dirty = true;
    }
  ImGui::EndChild();
  refresh();
  if (ed_.fit_hidden) ImGui::TextDisabled(wxstr(1663), ed_.fit_hidden);

  // 결과: 한 줄에 네 장(사용자 결정 2026-12-16)
  std::map<wx::Cid, int> have;
  for (wx::Cid c : ed_.deck.main) ++have[c];
  for (wx::Cid c : ed_.deck.lrig) ++have[c];
  const float bar_y = bottom - bar;
  ImGui::BeginChild("results", ImVec2(w - 2 * g, bar_y - ImGui::GetCursorScreenPos().y));
  if (changed) ImGui::SetScrollY(0);
  constexpr int kPerRow = 4;
  const float tw = std::floor((w - 2 * g - ImGui::GetStyle().ScrollbarSize - g * kPerRow) / kPerRow), row_h = tw * kRatio + g;
  const auto& results = ed_.results;
  ImGuiListClipper clip;
  clip.Begin((static_cast<int>(results.size()) + kPerRow - 1) / kPerRow, row_h);
  while (clip.Step())
    for (int row = clip.DisplayStart; row < clip.DisplayEnd; ++row) {
      const ImVec2 o = ImGui::GetCursorScreenPos();
      for (int k = 0; k < kPerRow; ++k) {
        const size_t i = static_cast<size_t>(row) * kPerRow + static_cast<size_t>(k);
        if (i >= results.size()) break;
        const auto it = have.find(results[i]);
        ed_tile(results[i], 1, it == have.end() ? 0 : it->second, ImVec2(o.x + static_cast<float>(k) * (tw + g), o.y), tw, true);
      }
      ImGui::SetCursorScreenPos(o);
      ImGui::Dummy(ImVec2(1, row_h - ImGui::GetStyle().ItemSpacing.y));
    }
  ImGui::EndChild();

  // 덱 요약 줄: 장수와 방금 넣은 카드. 누르면 「덱」
  const ImVec2 a(0, bar_y), b(w, bottom);
  ImDrawList* dl = ImGui::GetWindowDrawList();
  dl->AddRectFilled(a, ImVec2(w, b.y + safe_bottom_), IM_COL32(22, 27, 40, 255));
  dl->AddLine(a, ImVec2(b.x, a.y), IM_COL32(84, 94, 124, 255), 3 * U);
  const float fs = ImGui::GetFontSize(), th = bar - 28 * U, cw = th / kRatio;
  char line[64];
  std::snprintf(line, sizeof line, wxstr(1666), ed_.deck.lrig.size());
  dl->AddText(ImVec2(a.x + 24 * U, a.y + bar * 0.28f - fs / 2), IM_COL32(220, 224, 235, 255), line);
  std::snprintf(line, sizeof line, wxstr(1665), ed_.deck.main.size());
  dl->AddText(ImVec2(a.x + 24 * U, a.y + bar * 0.7f - fs / 2), ed_.deck.main.size() == 40 ? IM_COL32(130, 230, 130, 255) : IM_COL32(255, 190, 90, 255), line);
  std::vector<wx::Cid> show;  // 최근 것이 왼쪽. 아직 없으면 메인 덱 끝에서부터
  for (auto it = ed_.recent.rbegin(); it != ed_.recent.rend() && show.size() < 5; ++it)
    if (have.count(*it)) show.push_back(*it);
  for (auto it = ed_.deck.main.rbegin(); it != ed_.deck.main.rend() && show.size() < 5; ++it)
    if (std::find(show.begin(), show.end(), *it) == show.end()) show.push_back(*it);
  for (size_t i = 0; i < show.size(); ++i) {
    const ImVec2 p(380 * U + static_cast<float>(i) * (cw + 10 * U), a.y + 14 * U);
    if (p.x + cw > b.x - 70 * U) break;
    if (const Texture& t = tex_.card(show[i]); t.id) card_image(dl, t, p, ImVec2(p.x + cw, p.y + th));
    else dl->AddRectFilled(p, ImVec2(p.x + cw, p.y + th), IM_COL32(60, 66, 84, 255));
  }
  dl->AddText(ImVec2(b.x - 54 * U, (a.y + b.y - fs) / 2), IM_COL32(150, 160, 185, 255), "▶");
  ImGui::SetCursorScreenPos(a);
  if (ImGui::InvisibleButton("summary", ImVec2(w, bar))) ed_.tab = 1;
}

void App::ed_deck_tab(float w, float h) {
  const float U = w / 1080, g = kGap * U, bar = 150 * U;
  const ImVec2 start = ImGui::GetCursorScreenPos();
  ImGui::BeginChild("deck", ImVec2(w - 2 * g, h - bar), 0, ImGuiWindowFlags_NoScrollbar);
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const ImVec4 warn(1.0f, 0.75f, 0.35f, 1), good(0.5f, 0.9f, 0.5f, 1);
  ImGui::Text(wxstr(1666), ed_.deck.lrig.size());
  if (!ed_.message.empty() && !ed_.dirty) {
    ImGui::SameLine(0, 3 * g);
    ImGui::TextDisabled("%s", ed_.message.c_str());
  }
  if (!ed_.deck.lrig.empty()) ed_tiles(true, 5);
  ImGui::Dummy(ImVec2(0, g / 2));
  // 메인 덱: 장수·라이프 버스트·레벨별 장수
  int lb = 0, spells = 0;
  std::map<int, int> levels;
  for (wx::Cid c : ed_.deck.main)
    if (const wxtest::CardEntry* e = db_.entry(c)) {
      lb += e->life_burst ? 1 : 0;
      if (e->type & wx::TYPE_SPELL) ++spells;
      else ++levels[e->level];
    }
  ImGui::TextColored(ed_.deck.main.size() == 40 ? good : warn, wxstr(1665), ed_.deck.main.size());
  char text[64];
  std::snprintf(text, sizeof text, wxstr(1667), lb);
  ImGui::SameLine(ImGui::GetContentRegionMax().x - ImGui::CalcTextSize(text).x);
  ImGui::TextDisabled("%s", text);
  if (!ed_.deck.main.empty()) {
    std::vector<std::string> cells;
    for (const auto& [lv, n] : levels) cells.push_back("Lv" + std::to_string(lv) + "  " + std::to_string(n));
    if (spells) cells.push_back(std::string(kTypeFilters[8].label) + "  " + std::to_string(spells));
    const float cell_h = ImGui::GetFontSize() * 1.6f, cw = (ImGui::GetContentRegionAvail().x - g * static_cast<float>(cells.size() - 1)) / static_cast<float>(cells.size());
    const ImVec2 o = ImGui::GetCursorScreenPos();
    for (size_t i = 0; i < cells.size(); ++i) {
      const ImVec2 a(o.x + static_cast<float>(i) * (cw + g), o.y), b(a.x + cw, a.y + cell_h);
      const float fs = ImGui::GetFontSize() * 0.85f;
      const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, cells[i].c_str());
      dl->AddRectFilled(a, b, IM_COL32(28, 34, 48, 255), 10 * U);
      dl->AddRect(a, b, IM_COL32(84, 94, 124, 255), 10 * U, 0, 2.0f);
      dl->AddText(ImGui::GetFont(), fs, ImVec2((a.x + b.x - ts.x) / 2, (a.y + b.y - ts.y) / 2), IM_COL32(220, 224, 235, 255), cells[i].c_str());
    }
    ImGui::Dummy(ImVec2(0, cell_h));
    ed_tiles(false, 5);
  }
  if (ed_.deck.lrig.empty() && ed_.deck.main.empty()) ImGui::TextWrapped("%s", wxstr(1658));
  ImGui::EndChild();

  // 아래 줄: 덱 검사 결과(누르면 전부)와 「카드 찾기」
  const ImVec2 a(0, start.y + h - bar), b(w, a.y + bar);
  dl = ImGui::GetWindowDrawList();
  dl->AddRectFilled(a, ImVec2(w, b.y + safe_bottom_), IM_COL32(22, 27, 40, 255));
  dl->AddLine(a, ImVec2(b.x, a.y), IM_COL32(84, 94, 124, 255), 3 * U);
  const float bw = 300 * U, tx = a.x + 24 * U, tw = w - bw - 60 * U, fs = ImGui::GetFontSize();
  std::string msg = ed_.problems.empty() ? std::string(wxstr(1659)) : ed_.problems.front();
  if (ed_.problems.size() > 1) msg += "  (+" + std::to_string(ed_.problems.size() - 1) + ")";
  const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, tw, msg.c_str());
  dl->PushClipRect(a, b, true);
  dl->AddText(ImGui::GetFont(), fs, ImVec2(tx, a.y + std::max(6 * U, (bar - ts.y) / 2)), ed_.problems.empty() ? IM_COL32(130, 230, 130, 255) : IM_COL32(255, 150, 120, 255),
              msg.c_str(), nullptr, tw);
  dl->PopClipRect();
  ImGui::SetCursorScreenPos(a);
  if (ImGui::InvisibleButton("check", ImVec2(w - bw - 30 * U, bar))) ImGui::OpenPopup("problems");
  ImGui::SetCursorScreenPos(ImVec2(b.x - bw - g, a.y + 20 * U));
  ImGui::PushStyleColor(ImGuiCol_Button, IM_COL32(60, 120, 220, 255));
  if (ImGui::Button(wxstr(1661), ImVec2(bw, bar - 40 * U))) ed_.tab = 0;
  ImGui::PopStyleColor();
  ImGui::SetNextWindowPos(ImVec2(w / 2, a.y - g), ImGuiCond_Always, ImVec2(0.5f, 1));
  if (ImGui::BeginPopup("problems")) {
    ImGui::PushTextWrapPos(w * 0.9f);
    if (ed_.problems.empty()) ImGui::TextColored(good, wxstr(1068), kFormatLabels[format_index(ed_.deck.format)]);
    for (const auto& p : ed_.problems) ImGui::TextColored(ImVec4(1, 0.5f, 0.4f, 1), "· %s", p.c_str());
    ImGui::PopTextWrapPos();
    ImGui::EndPopup();
  }
}

void App::ed_card_sheet(ImVec2 size) {
  if (!ed_.card) return;
  if (!ImGui::IsPopupOpen("##card")) ImGui::OpenPopup("##card");
  const float U = size.x / 1080, g = kGap * U, h = 1420 * U;
  ImGui::SetNextWindowPos(ImVec2(0, size.y - h));
  ImGui::SetNextWindowSize(ImVec2(size.x, h));
  if (!ImGui::BeginPopupModal("##card", nullptr, ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings)) {
    ed_.card = 0;
    return;
  }
  const wx::Cid cid = ed_.card;
  const wxtest::CardEntry* e = db_.entry(cid);
  const bool lrig = e && lrig_side(e->type);
  ed_fix_idx();
  auto& cards = lrig ? ed_.deck.lrig : ed_.deck.main;
  auto& idx = lrig ? ed_.deck.lrig_idx : ed_.deck.main_idx;

  // 왼쪽 그림, 오른쪽 전문(대전 화면의 카드 정보와 같다)
  const float iw = 360 * U, ih = iw * kRatio;
  const ImVec2 a = ImGui::GetCursorScreenPos();
  if (const Texture& t = tex_.card(cid, ed_.card_print); t.id) card_image(ImGui::GetWindowDrawList(), t, a, ImVec2(a.x + iw, a.y + ih));
  else ImGui::GetWindowDrawList()->AddRectFilled(a, ImVec2(a.x + iw, a.y + ih), IM_COL32(60, 66, 84, 255));
  ImGui::Dummy(ImVec2(iw, ih));
  ImGui::SameLine(0, 2 * g);
  preview_cid_ = preview_idx_cid_ = cid;
  preview_idx_ = ed_.card_print;
  preview_handle_ = 0;
  ImGui::BeginChild("text", ImVec2(0, ih), 0, ImGuiWindowFlags_NoScrollbar);
  draw_card_info();
  ImGui::EndChild();

  // 장수
  const int n = static_cast<int>(std::count(cards.begin(), cards.end(), cid));
  const float bw = (ImGui::GetContentRegionAvail().x - 4 * g) / 3, bh = 140 * U;
  ImGui::Dummy(ImVec2(0, g));
  auto big = [&](const char* label) {  // 큰 글자 버튼
    ImGui::SetWindowFontScale(2);
    const bool pressed = ImGui::Button(label, ImVec2(bw, bh));
    ImGui::SetWindowFontScale(1);
    return pressed;
  };
  ImGui::BeginDisabled(n == 0);
  if (big("－")) ed_remove_one(cid);
  ImGui::EndDisabled();
  ImGui::SameLine(0, 2 * g);
  char label[64];
  std::snprintf(label, sizeof label, wxstr(1656), n);
  {
    const ImVec2 c = ImGui::GetCursorScreenPos(), ts = ImGui::CalcTextSize(label);
    ImGui::GetWindowDrawList()->AddText(ImVec2(c.x + (bw - ts.x) / 2, c.y + (bh - ts.y) / 2), IM_COL32_WHITE, label);
    ImGui::Dummy(ImVec2(bw, bh));
  }
  ImGui::SameLine(0, 2 * g);
  if (big("＋")) {
    ed_add(cid, ed_.card_print);
    ed_.touched.insert(cid);
    std::erase(ed_.recent, cid);
    ed_.recent.push_back(cid);
  }

  if (n > 0 && lrig && e->level == 0 && (e->type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG))) {
    const auto center = ed_.deck.start_center;
    const auto assists = ed_.deck.start_assists;
    ImGui::Dummy(ImVec2(0, 0));
    ed_start_items(cid);
    if (center != ed_.deck.start_center || assists != ed_.deck.start_assists) ed_validate();
  }
  // 판본: 누르면 덱에 있는 이 카드가 모두 그 판본이 되고, 다음에 넣는 것도 그 판본
  if (const int prints = db_.print_count(cid); prints > 1) {
    ImGui::TextDisabled(wxstr(1093), ed_.card_print, prints);
    const float pw = 170 * U, ph = pw * kRatio;
    ImGui::BeginChild("prints", ImVec2(0, ph + ImGui::GetStyle().ScrollbarSize + g), 0, ImGuiWindowFlags_HorizontalScrollbar);
    ImDrawList* dl = ImGui::GetWindowDrawList();
    for (int i = 1; i <= prints; ++i) {
      if (i > 1) ImGui::SameLine(0, g);
      const ImVec2 pa = ImGui::GetCursorScreenPos(), pb(pa.x + pw, pa.y + ph);
      ImGui::PushID(i);
      if (ImGui::InvisibleButton("p", ImVec2(pw, ph))) {
        ed_.card_print = i;
        for (size_t k = 0; k < cards.size(); ++k)
          if (cards[k] == cid && idx[k] != i) {
            idx[k] = i;
            ed_.dirty = true;
          }
      }
      ImGui::PopID();
      if (!ImGui::IsRectVisible(pa, pb)) continue;  // 화면 밖 판본은 그림을 읽지 않는다
      if (const Texture& t = tex_.card(cid, i); t.id) card_image(dl, t, pa, pb);
      else dl->AddRectFilled(pa, pb, IM_COL32(60, 66, 84, 255));
      if (i == ed_.card_print) dl->AddRect(pa, pb, IM_COL32(255, 160, 40, 255), 0, 0, 4.0f);
    }
    ImGui::EndChild();
  }
  // 바깥을 누르면 닫는다
  if (ImGui::IsMouseClicked(0) && ImGui::GetIO().MousePos.y < size.y - h) {
    ed_.card = 0;
    ImGui::CloseCurrentPopup();
  }
  ImGui::EndPopup();
}

void App::draw_deck_editor_portrait(ImVec2 size) {
  if (!ed_.lists_ready && db_.is_open()) ed_build_lists();
  if (ed_.results_dirty) ed_refresh_results();
  if (!draw_skin_bg("deck_bg", ImVec2(0, 0), size, 150)) draw_skin_bg("menu_bg", ImVec2(0, 0), size, 150);
  const float U = size.x / 1080, g = kGap * U, hi = size.y - safe_bottom_;
  ImGui::SetNextWindowPos(ImVec2(0, 0));
  ImGui::SetNextWindowSize(size);
  ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 0);
  ImGui::PushStyleColor(ImGuiCol_WindowBg, IM_COL32(16, 20, 30, 150));
  ImGui::Begin("##deckm", nullptr,
               ImGuiWindowFlags_NoDecoration | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoScrollWithMouse |
                   ImGuiWindowFlags_NoBringToFrontOnFocus | ImGuiWindowFlags_NoSavedSettings);
  ImGui::PopStyleColor();
  ImGui::PopStyleVar();

  // 맨 윗줄
  const float bh = 116 * U;
  auto leave = [&] {
    if (ed_.dirty) ed_.pending_file = -3;
    else screen_ = Screen::Menu;
  };
  ImGui::SetCursorScreenPos(ImVec2(g, safe_top_ + g));
  ImGui::PushStyleVar(ImGuiStyleVar_FramePadding, ImVec2(18 * U, (bh - ImGui::GetFontSize()) / 2));
  if (ImGui::Button("←", ImVec2(110 * U, bh))) leave();
  ImGui::SameLine(0, g);
  ImGui::SetNextItemWidth(500 * U);
  const std::string cur = (ed_.dirty ? "* " : "") + std::string(ed_.name);
  if (ImGui::BeginCombo("##decks", cur.c_str(), ImGuiComboFlags_HeightLarge)) {
    for (int i = 0; i < static_cast<int>(decks_.size()); ++i)
      if ((ed_.show_ai || !is_ai_deck(decks_[i]) || i == ed_.file) && row(decks_[i].c_str(), i == ed_.file)) {
        if (ed_.dirty) ed_.pending_file = i;
        else ed_load(i);
      }
    ImGui::EndCombo();
  }
  ImGui::SameLine(0, g);
  ImGui::BeginDisabled(!ed_.dirty && ed_.file >= 0);
  ImGui::PushStyleColor(ImGuiCol_Button, IM_COL32(60, 120, 220, 255));
  if (ImGui::Button(wxstr(1082), ImVec2(200 * U, bh))) {
    if (ed_.file >= 0) ed_save(decks_[ed_.file]);
    else ed_.ask = "save_as";
  }
  ImGui::PopStyleColor();
  ImGui::EndDisabled();
  ImGui::SameLine(0, g);
  if (ImGui::Button(wxstr(1668), ImVec2(size.x - g - ImGui::GetCursorScreenPos().x, bh))) ImGui::OpenPopup("deck_menu");
  ImGui::PopStyleVar();
  const float wide = size.x * 0.96f, pop_y = safe_top_ + 2 * g + bh;
  ImGui::SetNextWindowPos(ImVec2(size.x / 2, pop_y), ImGuiCond_Always, ImVec2(0.5f, 0));
  ImGui::SetNextWindowSize(ImVec2(wide, 0));
  if (ImGui::BeginPopup("deck_menu")) {
    ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, ImVec2(ImGui::GetStyle().ItemSpacing.x, 2 * g));
    ed_toolbar();
    ImGui::PopStyleVar();
    ImGui::EndPopup();
  }

  // 두 화면
  {
    const float tw = (size.x - 3 * g) / 2;
    char deck_label[64];
    std::snprintf(deck_label, sizeof deck_label, wxstr(1662), ed_.deck.main.size());
    for (int i = 0; i < 2; ++i) {
      const bool on = ed_.tab == i;
      const ImVec2 a(g + static_cast<float>(i) * (tw + g), safe_top_ + 2 * g + bh);
      ImGui::SetCursorScreenPos(a);
      ImGui::PushStyleColor(ImGuiCol_Button, on ? IM_COL32(44, 66, 110, 255) : IM_COL32(26, 31, 44, 255));
      if (ImGui::Button((std::string(i ? deck_label : wxstr(1661)) + "###tab" + std::to_string(i)).c_str(), ImVec2(tw, bh))) ed_.tab = i;
      ImGui::PopStyleColor();
      if (on) ImGui::GetWindowDrawList()->AddRectFilled(ImVec2(a.x, a.y + bh - 8 * U), ImVec2(a.x + tw, a.y + bh), IM_COL32(120, 180, 255, 255));
    }
  }
  const float top = safe_top_ + 3 * g + 2 * bh;
  ImGui::SetCursorScreenPos(ImVec2(g, top));
  ImGui::BeginGroup();
  if (ed_.tab == 0) ed_find_tab(size.x, hi - top);
  else ed_deck_tab(size.x, hi - top);
  ImGui::EndGroup();

  ed_dialogs();
  ed_card_sheet(size);
  ImGui::End();

  // 뒤로 버튼·Esc: 창 → 메뉴로
  if ((ImGui::IsKeyPressed(ImGuiKey_AppBack) || ImGui::IsKeyPressed(ImGuiKey_Escape)) && !ImGui::GetIO().WantTextInput) {
    if (ImGui::IsPopupOpen(nullptr, ImGuiPopupFlags_AnyPopupId | ImGuiPopupFlags_AnyPopupLevel)) {
      ed_.card = 0;
      ed_.pending_file = -2;
      ImGui::ClosePopupToLevel(0, true);
    } else {
      leave();
    }
  }
}

void App::dev_deck_edit(const std::string& deck) {
  reload_deck_list();
  screen_ = Screen::DeckEdit;
  const auto it = std::find(decks_.begin(), decks_.end(), deck);
  if (it == decks_.end()) return;
  ed_.opened = true;
  ed_load(static_cast<int>(it - decks_.begin()));
}

}  // namespace wxframe
