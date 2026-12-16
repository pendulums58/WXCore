// 세로 화면(폰)의 덱 편집기. 덱 읽기·저장·검사·검색·필터는 deck_editor.cpp의 것을 그대로 쓰고 배치와 조작만 다르다.
//   위: 메뉴로·덱 고르기·저장·덱 검사·≡(이름·포맷·새 덱·삭제 등)
//   가운데: 루리그 덱·메인 덱(같은 카드는 한 장으로 묶어 ×N)
//   아래: 검색 판. 손잡이를 끌면 화면 가득·보통·접음
// 카드를 누르면 카드 창(전문, 장수 -·+, 판본, 시작 루리그), 검색 결과의 +는 바로 한 장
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

void App::ed_tile(wx::Cid cid, int print, int count, ImVec2 a, float w, bool plus) {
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
  if (plus) {  // 그림보다 먼저 놓아야 +가 눌린다. 누르는 자리는 동그라미보다 넓게
    const float r = w * 0.15f, hit = w * 0.42f;
    const ImVec2 c(b.x - r * 1.15f, a.y + r * 1.15f);
    ImGui::SetCursorScreenPos(ImVec2(b.x - hit, a.y));
    if (ImGui::InvisibleButton("add", ImVec2(hit, hit))) ed_add(cid);
    dl->AddCircleFilled(c, r, ImGui::IsItemActive() ? IM_COL32(90, 210, 130, 255) : IM_COL32(40, 150, 80, 235));
    dl->AddLine(ImVec2(c.x - r * 0.5f, c.y), ImVec2(c.x + r * 0.5f, c.y), IM_COL32_WHITE, r * 0.2f);
    dl->AddLine(ImVec2(c.x, c.y - r * 0.5f), ImVec2(c.x, c.y + r * 0.5f), IM_COL32_WHITE, r * 0.2f);
  }
  ImGui::SetCursorScreenPos(a);
  if (ImGui::InvisibleButton("card", ImVec2(w, h))) {
    ed_.card = cid;
    ed_.card_print = print;
  }
  ImGui::PopID();
  ed_badge(dl, a, h, cid);
  if (count > 0) count_badge(dl, b, w, count);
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
    ed_tile(g.cid, g.print, g.n > 1 ? g.n : 0, a, w, false);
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

void App::ed_search_sheet(float w, float h) {
  const float U = w / 1080, g = kGap * U;
  ImGui::PushStyleColor(ImGuiCol_ChildBg, IM_COL32(24, 29, 43, 245));
  ImGui::PushStyleVar(ImGuiStyleVar_ChildRounding, 24 * U);
  ImGui::BeginChild("sheet", ImVec2(w, h), ImGuiChildFlags_AlwaysUseWindowPadding, ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoScrollWithMouse);
  ImGui::PopStyleVar();
  ImGui::PopStyleColor();
  // 손잡이: 끌면 따라오고, 놓으면 가까운 자리로(draw_deck_editor_portrait). 그냥 누르면 화면 가득과 보통을 오간다
  const ImVec2 p = ImGui::GetWindowPos();
  const float slop = ImGui::GetFontSize() * 0.6f;
  ImGui::SetCursorScreenPos(p);
  if (ImGui::InvisibleButton("handle", ImVec2(w, 44 * U)) && ImGui::GetIO().MouseDragMaxDistanceSqr[0] < slop * slop)
    ed_.sheet_stop = ed_.sheet_stop == 1 ? 0 : 1;
  if (ImGui::IsItemActive()) ed_.sheet_y += ImGui::GetIO().MouseDelta.y;
  ImGui::GetWindowDrawList()->AddRectFilled(ImVec2(p.x + w / 2 - 70 * U, p.y + 16 * U), ImVec2(p.x + w / 2 + 70 * U, p.y + 26 * U),
                                            ImGui::IsItemActive() ? IM_COL32(220, 225, 240, 255) : IM_COL32(140, 150, 175, 255), 5 * U);
  ImGui::PushStyleVar(ImGuiStyleVar_FramePadding, ImVec2(16 * U, 18 * U));
  const bool typing = ed_query_box();
  ImGui::PopStyleVar();
  if (typing) ed_.sheet_stop = 0;  // 글자를 치기 시작하면 키보드에 안 가리게 올린다
  // 종류: 다시 누르면 전부로
  const ImVec4 on_col = ImGui::ColorConvertU32ToFloat4(IM_COL32(60, 120, 220, 255));
  const float bh = 62 * U;
  ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, ImVec2(7 * U, ImGui::GetStyle().ItemSpacing.y));
  for (int i = 1; i < static_cast<int>(std::size(kTypeFilters)); ++i) {
    const bool on = ed_.type == i;
    if (i > 1) {
      ImGui::SameLine();
      if (ImGui::GetContentRegionAvail().x < ImGui::CalcTextSize(kTypeFilters[i].label).x + ImGui::GetStyle().FramePadding.x * 2) ImGui::NewLine();
    }
    if (on) ImGui::PushStyleColor(ImGuiCol_Button, on_col);
    if (ImGui::Button(kTypeFilters[i].label, ImVec2(0, bh))) {
      ed_.type = on ? 0 : i;
      ed_.results_dirty = true;
    }
    if (on) ImGui::PopStyleColor();
  }
  ImGui::PopStyleVar();
  ed_color_toggles();
  ImGui::SameLine(0, 2 * g);
  {
    char label[64];
    const bool on = ed_detail_count() > 0;
    std::snprintf(label, sizeof label, wxstr(1657), ed_detail_count());
    if (on) ImGui::PushStyleColor(ImGuiCol_Button, on_col);
    if (ImGui::Button((std::string(label) + "###filter").c_str(), ImVec2(ImGui::GetContentRegionAvail().x, ImGui::GetFrameHeight() * 1.15f)))
      ImGui::OpenPopup("filters");
    if (on) ImGui::PopStyleColor();
  }
  const ImVec2 ds = ImGui::GetIO().DisplaySize;
  ImGui::SetNextWindowPos(ImVec2(ds.x / 2, safe_top_ + 100 * U), ImGuiCond_Always, ImVec2(0.5f, 0));
  ImGui::SetNextWindowSize(ImVec2(ds.x * 0.96f, 0));
  if (ImGui::BeginPopup("filters")) {
    ed_filters();
    ImGui::Dummy(ImVec2(0, g));
    if (ImGui::Button(wxstr(1388), ImVec2(-1, ImGui::GetFrameHeight() * 1.4f))) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  }
  if (ed_.results_dirty) ed_refresh_results();

  // 결과: 그림 다섯 장씩. 덱에 있는 장수도 같이
  std::map<wx::Cid, int> have;
  for (wx::Cid c : ed_.deck.main) ++have[c];
  for (wx::Cid c : ed_.deck.lrig) ++have[c];
  ImGui::BeginChild("results");
  constexpr int kPerRow = 5;
  const float pad = g, tw = std::floor((ImGui::GetContentRegionAvail().x - pad * (kPerRow - 1)) / kPerRow), row_h = tw * kRatio + pad;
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
        ed_tile(results[i], 1, it == have.end() ? 0 : it->second, ImVec2(o.x + static_cast<float>(k) * (tw + pad), o.y), tw, true);
      }
      ImGui::SetCursorScreenPos(o);
      ImGui::Dummy(ImVec2(1, row_h - ImGui::GetStyle().ItemSpacing.y));
    }
  ImGui::EndChild();
  ImGui::EndChild();
}

void App::ed_card_sheet(ImVec2 size) {
  if (!ed_.card) return;
  if (!ImGui::IsPopupOpen("##card")) ImGui::OpenPopup("##card");
  const float U = size.x / 1080, g = kGap * U, h = 1180 * U;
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
  const float iw = 400 * U, ih = iw * kRatio;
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
  const float bw = (ImGui::GetContentRegionAvail().x - 4 * g) / 3, bh = 110 * U;
  ImGui::Dummy(ImVec2(0, g));
  auto big = [&](const char* label) {  // 큰 글자 버튼
    ImGui::SetWindowFontScale(2);
    const bool pressed = ImGui::Button(label, ImVec2(bw, bh));
    ImGui::SetWindowFontScale(1);
    return pressed;
  };
  ImGui::BeginDisabled(n == 0);
  if (big("－"))
    for (size_t i = cards.size(); i-- > 0;)
      if (cards[i] == cid) {
        ed_remove(lrig, i);
        break;
      }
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
  if (big("＋")) ed_add(cid, ed_.card_print);

  if (n > 0 && lrig && e->level == 0 && (e->type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG))) {
    const auto center = ed_.deck.start_center;
    const auto assists = ed_.deck.start_assists;
    ed_start_items(cid);
    if (center != ed_.deck.start_center || assists != ed_.deck.start_assists) ed_validate();
  }
  // 판본: 누르면 덱에 있는 이 카드가 모두 그 판본이 되고, 다음에 넣는 것도 그 판본
  if (const int prints = db_.print_count(cid); prints > 1) {
    ImGui::TextDisabled(wxstr(1093), ed_.card_print, prints);
    const float pw = 130 * U, ph = pw * kRatio;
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
  const float bh = 76 * U;
  auto leave = [&] {
    if (ed_.dirty) ed_.pending_file = -3;
    else screen_ = Screen::Menu;
  };
  ImGui::SetCursorScreenPos(ImVec2(g, safe_top_ + g));
  ImGui::PushStyleVar(ImGuiStyleVar_FramePadding, ImVec2(ImGui::GetStyle().FramePadding.x, (bh - ImGui::GetFontSize()) / 2));
  if (ImGui::Button("←", ImVec2(84 * U, bh))) leave();
  ImGui::SameLine(0, g);
  ImGui::SetNextItemWidth(440 * U);
  const std::string cur = (ed_.dirty ? "* " : "") + std::string(ed_.name);
  if (ImGui::BeginCombo("##decks", cur.c_str(), ImGuiComboFlags_HeightLarge)) {
    for (int i = 0; i < static_cast<int>(decks_.size()); ++i)
      if ((ed_.show_ai || !is_ai_deck(decks_[i]) || i == ed_.file) && ImGui::Selectable(decks_[i].c_str(), i == ed_.file)) {
        if (ed_.dirty) ed_.pending_file = i;
        else ed_load(i);
      }
    ImGui::EndCombo();
  }
  ImGui::SameLine(0, g);
  ImGui::BeginDisabled(!ed_.dirty && ed_.file >= 0);
  ImGui::PushStyleColor(ImGuiCol_Button, IM_COL32(60, 120, 220, 255));
  if (ImGui::Button(wxstr(1082), ImVec2(120 * U, bh))) {
    if (ed_.file >= 0) ed_save(decks_[ed_.file]);
    else ed_.ask = "save_as";
  }
  ImGui::PopStyleColor();
  ImGui::EndDisabled();
  ImGui::SameLine(0, g);
  {
    char label[64];
    std::snprintf(label, sizeof label, wxstr(1655), ed_.problems.size());
    ImGui::PushStyleColor(ImGuiCol_Text, ed_.problems.empty() ? IM_COL32(130, 230, 130, 255) : IM_COL32(255, 140, 110, 255));
    if (ImGui::Button((std::string(ed_.problems.empty() ? wxstr(1659) : label) + "###check").c_str(), ImVec2(250 * U, bh))) ImGui::OpenPopup("check");
    ImGui::PopStyleColor();
  }
  ImGui::SameLine(0, g);
  if (ImGui::Button("≡", ImVec2(size.x - g - ImGui::GetCursorScreenPos().x, bh))) ImGui::OpenPopup("deck_menu");
  ImGui::PopStyleVar();
  const float wide = size.x * 0.96f, pop_y = safe_top_ + 2 * g + bh;
  ImGui::SetNextWindowPos(ImVec2(size.x / 2, pop_y), ImGuiCond_Always, ImVec2(0.5f, 0));
  if (ImGui::BeginPopup("check")) {
    ImGui::PushTextWrapPos(wide - 4 * g);
    if (ed_.problems.empty()) ImGui::TextColored(ImVec4(0.5f, 0.9f, 0.5f, 1), wxstr(1068), kFormatLabels[format_index(ed_.deck.format)]);
    for (const auto& p : ed_.problems) ImGui::TextColored(ImVec4(1, 0.5f, 0.4f, 1), "· %s", p.c_str());
    ImGui::PopTextWrapPos();
    ImGui::EndPopup();
  }
  ImGui::SetNextWindowPos(ImVec2(size.x / 2, pop_y), ImGuiCond_Always, ImVec2(0.5f, 0));
  ImGui::SetNextWindowSize(ImVec2(wide, 0));
  if (ImGui::BeginPopup("deck_menu")) {
    ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, ImVec2(ImGui::GetStyle().ItemSpacing.x, 2 * g));
    ed_toolbar();
    ImGui::PopStyleVar();
    ImGui::EndPopup();
  }

  // 검색 판의 자리: 화면 가득(요약 한 줄만 남긴다) / 보통 / 접음(검색창까지만).
  // 보통 자리는 덱 장수와 상관없이 고정한다: 카드를 넣을 때 판이 밀리면 +를 연달아 누르다 다른 것을 누른다
  const float line = ImGui::GetTextLineHeightWithSpacing(), top = safe_top_ + 2 * g + bh, area = hi - top;
  const float stops[3] = {top + line + g, top + area * 0.37f, hi - 170 * U};
  if (ed_.sheet_y < 0) ed_.sheet_y = stops[1];
  ed_.sheet_y = std::clamp(ed_.sheet_y, stops[0], stops[2]);

  int lb = 0;
  for (wx::Cid c : ed_.deck.main)
    if (const wxtest::CardEntry* e = db_.entry(c); e && e->life_burst) ++lb;
  char sum[160];
  std::snprintf(sum, sizeof sum, wxstr(1660), ed_.deck.lrig.size(), ed_.deck.main.size(), lb);
  ImGui::SetCursorScreenPos(ImVec2(g, top));
  ImGui::TextDisabled("%s", sum);
  if (!ed_.message.empty() && !ed_.dirty) {
    ImGui::SameLine(0, 3 * g);
    ImGui::TextDisabled("%s", ed_.message.c_str());
  }
  if (const float h = ed_.sheet_y - top - line - g; h > 60 * U) {
    ImGui::SetCursorScreenPos(ImVec2(g, top + line));
    ImGui::BeginChild("deck", ImVec2(size.x - 2 * g, h), 0, ImGuiWindowFlags_NoScrollbar);
    if (ed_.deck.lrig.empty() && ed_.deck.main.empty()) ImGui::TextWrapped("%s", wxstr(1658));
    if (!ed_.deck.lrig.empty()) ed_tiles(true, 10);
    if (!ed_.deck.main.empty()) ed_tiles(false, 7);
    ImGui::EndChild();
  }
  ImGui::SetCursorScreenPos(ImVec2(0, ed_.sheet_y));
  const float before = ed_.sheet_y;
  ed_search_sheet(size.x, hi - ed_.sheet_y);
  if (ed_.sheet_y != before) {  // 손잡이를 끄는 중: 놓으면 갈 가까운 자리
    ed_.sheet_stop = 0;
    for (int i = 1; i < 3; ++i)
      if (std::abs(stops[i] - ed_.sheet_y) < std::abs(stops[ed_.sheet_stop] - ed_.sheet_y)) ed_.sheet_stop = i;
  } else if (!ImGui::IsMouseDown(0)) {
    const float to = stops[ed_.sheet_stop];
    ed_.sheet_y += (to - ed_.sheet_y) * std::min(1.0f, ImGui::GetIO().DeltaTime * 14);
    if (std::abs(to - ed_.sheet_y) < 1) ed_.sheet_y = to;
  }

  ed_dialogs();
  ed_card_sheet(size);
  ImGui::End();

  // 뒤로 버튼·Esc: 창 → 검색 판 → 메뉴로
  if ((ImGui::IsKeyPressed(ImGuiKey_AppBack) || ImGui::IsKeyPressed(ImGuiKey_Escape)) && !ImGui::GetIO().WantTextInput) {
    if (ImGui::IsPopupOpen(nullptr, ImGuiPopupFlags_AnyPopupId | ImGuiPopupFlags_AnyPopupLevel)) {
      ed_.card = 0;
      ed_.pending_file = -2;
      ImGui::ClosePopupToLevel(0, true);
    } else if (ed_.sheet_stop == 0) {
      ed_.sheet_stop = 1;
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
