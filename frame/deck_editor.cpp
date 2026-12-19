// 덱 편집 화면. CyanPro(EDOPro) 덱 에디터 구성을 위크로스에 맞췄다.
//   왼쪽: 카드 정보(대전 화면과 같은 패널)
//   가운데: 위 덱 관리줄, 루리그 덱·메인 덱 그림, 아래 검증 결과
//   오른쪽: 검색 조건과 결과 목록
// 조작: 결과에서 우클릭·더블클릭 = 넣기, 휠클릭 = 판본 골라 넣기, 덱에서 우클릭 = 빼기, 레벨 0 루리그 클릭 = 시작 루리그 지정
#include <imgui.h>

#include <algorithm>
#include <bit>
#include <cfloat>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <map>
#include <set>

#include "deck_check.h"
#include "deck_editor.h"
#include "theme.h"
#include "view.h"

#include "strings.h"
namespace wxframe {


void App::draw_deck_editor(ImVec2 size) {
  // 처음 들어오면 첫 덱을 연다
  // (새 덱도 파일 없음·빈 상태라 그 조건으로 고르면 바로 첫 덱으로 덮인다)
  if (!ed_.opened) {
    ed_.opened = true;
    reload_deck_list();
    // AI 덱(AI_*)은 숨겨 두므로 첫 일반 덱을 연다
    const auto first = std::find_if(decks_.begin(), decks_.end(), [](const std::string& n) { return !is_ai_deck(n); });
    if (first != decks_.end()) ed_load(static_cast<int>(first - decks_.begin()));
    if (ed_.file < 0) {  // 덱이 없거나 첫 덱을 못 읽었다(이유는 남긴다)
      const std::string why = ed_.message;
      ed_new();
      ed_.message = why;
    }
  }
  if (portrait()) return draw_deck_editor_portrait(size);
  const float left_w = std::clamp(size.x * 0.22f, 240.0f, 420.0f);
  const float right_w = std::clamp(size.x * 0.24f, 300.0f, 460.0f);
  // 배경 그림: 덱 에디터 전용(deck_bg), 없으면 메뉴 배경. 덱·검색 창은 그림이 비치게
  const bool bg = draw_skin_bg("deck_bg", ImVec2(left_w, 0), ImVec2(size.x - left_w, size.y), 120) ||
                  draw_skin_bg("menu_bg", ImVec2(0, 0), size, 90);
  draw_info_panel(ImVec2(0, 0), ImVec2(left_w, size.y));
  // 배경 그림이 있으면 덱 창은 비치게(카드 그림 구간), 글자 줄(툴바·덱 머리줄·검사 결과)은 불투명한 유리 띠를 따로 깐다.
  // 검색 창은 전부 글자라 테마 창 바탕 그대로(거의 불투명)
  if (bg) ImGui::PushStyleColor(ImGuiCol_WindowBg, theme::bg(0.55f));

  const ImGuiWindowFlags fixed =
      ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize | ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoTitleBar;
  ImGui::SetNextWindowPos(ImVec2(left_w, 0));
  ImGui::SetNextWindowSize(ImVec2(size.x - left_w - right_w, size.y));
  ImGui::Begin(wxstr(1099), nullptr, fixed);
  if (bg) ImGui::PopStyleColor();
  theme::begin_box(bg ? theme::Box::Solid : theme::Box::Glass);
  ed_toolbar();
  theme::end_box();
  if (!bg) ImGui::Separator();
  ed_deck_area(bg);
  ImGui::End();

  ImGui::SetNextWindowPos(ImVec2(size.x - right_w, 0));
  ImGui::SetNextWindowSize(ImVec2(right_w, size.y));
  ImGui::Begin(wxstr(1098), nullptr, fixed);
  ed_search_panel();
  ImGui::End();
  // 판본 줄(왼쪽 클릭으로 고른 덱 카드)은 어디든 우클릭하거나 Esc로 닫는다
  if (ImGui::IsMouseClicked(ImGuiMouseButton_Right) ||
      (ImGui::IsKeyPressed(ImGuiKey_Escape) && !ImGui::GetIO().WantTextInput))
    ed_.sel = -1;
}

void App::ed_new() {
  ed_.flash = 0;
  ed_.touched.clear();
  ed_.file = -1;
  ed_.deck = wxtest::DeckFile{};
  ed_.deck.format = "diva";
  ed_.pool = pool_of(ed_.deck.format);
  ed_.sel = -1;
  std::snprintf(ed_.name, sizeof ed_.name, wxstr(1089));
  ed_.save_as[0] = 0;
  ed_.dirty = false;
  ed_.results_dirty = true;
  ed_.message.clear();
  ed_validate();
}

void App::ed_load(int file) {
  if (file < 0 || file >= static_cast<int>(decks_.size())) return;
  wxtest::DeckFile d;
  std::string err;
  if (!wxtest::load_deck(wxtest::data_dir() + "/decks/" + decks_[file] + ".json", db_, d, err)) {
    ed_.message = wxstr(1097) + err;
    return;
  }
  ed_.flash = 0;
  ed_.touched.clear();
  ed_.file = file;
  ed_.deck = std::move(d);
  ed_.pool = pool_of(ed_.deck.format);
  ed_.sel = -1;
  std::snprintf(ed_.name, sizeof ed_.name, "%s", ed_.deck.name.c_str());
  std::snprintf(ed_.save_as, sizeof ed_.save_as, "%s", decks_[file].c_str());
  ed_.dirty = false;
  ed_.results_dirty = true;
  ed_.message.clear();
  ed_validate();
}

bool App::ed_save(const std::string& file_stem) {
  // 파일 이름에 못 쓰는 글자는 _로
  std::string stem = file_stem;
  for (char& c : stem)
    if (std::strchr("\\/:*?\"<>|", c)) c = '_';
  if (stem.empty()) {
    ed_.message = wxstr(1096);
    return false;
  }
  ed_.deck.name = ed_.name;
  std::string err;
  if (!wxtest::save_deck(wxtest::data_dir() + "/decks/" + stem + ".json", ed_.deck, err)) {
    ed_.message = wxstr(1095) + err;
    return false;
  }
  reload_deck_list();
  ed_.file = static_cast<int>(std::find(decks_.begin(), decks_.end(), stem) - decks_.begin());
  std::snprintf(ed_.save_as, sizeof ed_.save_as, "%s", stem.c_str());
  ed_.dirty = false;
  ed_.message = wxstr(1094) + stem + ".json";
  return true;
}

void App::ed_add(wx::Cid cid, int print) {
  const wxtest::CardEntry* e = db_.entry(cid);
  if (!e) return;
  const bool lrig = lrig_side(e->type);
  ed_fix_idx();
  auto& dst = lrig ? ed_.deck.lrig : ed_.deck.main;
  auto& idx = lrig ? ed_.deck.lrig_idx : ed_.deck.main_idx;
  // 같은 카드 옆에 넣는다
  auto it = std::find(dst.rbegin(), dst.rend(), cid);
  const auto pos = it == dst.rend() ? dst.size() : static_cast<size_t>(it.base() - dst.begin());
  dst.insert(dst.begin() + static_cast<std::ptrdiff_t>(pos), cid);
  idx.insert(idx.begin() + static_cast<std::ptrdiff_t>(pos), print);
  ed_.sel = -1;
  // 레벨 0 루리그는 비어 있는 시작 자리에 바로 둔다
  if (lrig && e->level == 0) {
    // 디바의 어시스트는 자리라 보통 루리그 카드가 온다(WXDi-D01: 타윌=놀·움르=놀)
    if ((e->type & wx::TYPE_LRIG) && !ed_.deck.start_center) ed_.deck.start_center = cid;
    else if (ed_.deck.format == "diva" && (e->type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG)) &&
             ed_.deck.start_assists.size() < 2 &&
             ed_.deck.start_center != cid &&
             std::count(ed_.deck.start_assists.begin(), ed_.deck.start_assists.end(), cid) == 0)
      ed_.deck.start_assists.push_back(cid);
  }
  ed_.dirty = true;
  ed_validate();
}

void App::ed_remove(bool lrig, size_t index) {
  ed_fix_idx();
  auto& src = lrig ? ed_.deck.lrig : ed_.deck.main;
  auto& idx = lrig ? ed_.deck.lrig_idx : ed_.deck.main_idx;
  if (index >= src.size()) return;
  const wx::Cid cid = src[index];
  src.erase(src.begin() + static_cast<std::ptrdiff_t>(index));
  idx.erase(idx.begin() + static_cast<std::ptrdiff_t>(index));
  ed_.sel = -1;
  // 덱에서 다 빠지면 시작 루리그에서도 뺀다
  if (std::count(src.begin(), src.end(), cid) == 0) {
    if (ed_.deck.start_center == cid) ed_.deck.start_center = 0;
    std::erase(ed_.deck.start_assists, cid);
  }
  ed_.dirty = true;
  ed_validate();
}

// 루리그 덱: 종류 → 레벨 낮은 것부터. 메인 덱: 라이프 버스트 있는 것 먼저, 그 안에서 시그니(레벨 높은 것부터) → 스펠(사용자 결정 2026-12-18)
void App::ed_order(wxtest::DeckFile& d) {
  auto key = [&](wx::Cid c, bool lrig) {
    const wxtest::CardEntry* e = db_.entry(c);
    const int level = e ? e->level : 0;
    return std::make_tuple(lrig || (e && e->life_burst) ? 0 : 1, e ? type_rank(e->type) : 9, lrig ? level : -level, c);
  };
  for (bool lrig : {true, false}) {
    auto& cards = lrig ? d.lrig : d.main;
    auto& idx = lrig ? d.lrig_idx : d.main_idx;
    idx.resize(cards.size(), 1);
    std::vector<std::pair<wx::Cid, int>> v;
    for (size_t i = 0; i < cards.size(); ++i) v.emplace_back(cards[i], idx[i]);
    std::stable_sort(v.begin(), v.end(), [&](const auto& a, const auto& b) {
      return std::make_tuple(key(a.first, lrig), a.second) < std::make_tuple(key(b.first, lrig), b.second);
    });
    for (size_t i = 0; i < v.size(); ++i) std::tie(cards[i], idx[i]) = v[i];
  }
}

void App::ed_sort() {
  ed_order(ed_.deck);
  ed_.sel = -1;
  ed_.dirty = true;
}

void App::ed_fix_idx() {
  ed_.deck.main_idx.resize(ed_.deck.main.size(), 1);
  ed_.deck.lrig_idx.resize(ed_.deck.lrig.size(), 1);
}

void App::ed_print_strip() {
  ed_fix_idx();
  auto& cards = ed_.sel_lrig ? ed_.deck.lrig : ed_.deck.main;
  auto& idx = ed_.sel_lrig ? ed_.deck.lrig_idx : ed_.deck.main_idx;
  if (ed_.sel < 0 || ed_.sel >= static_cast<int>(cards.size())) {
    ed_.sel = -1;
    return;
  }
  const wx::Cid cid = cards[ed_.sel];
  const int n = db_.print_count(cid);
  int& cur = idx[ed_.sel];
  ImGui::Text(wxstr(1093), cur, n);
  if (n > 1) {
    ImGui::SameLine();
    if (small_button(wxstr(1092)))  // 덱의 같은 카드를 모두 이 판본으로
      for (size_t i = 0; i < cards.size(); ++i)
        if (cards[i] == cid && idx[i] != cur) {
          idx[i] = cur;
          ed_.dirty = true;
        }
  }
  const float th = ImGui::GetTextLineHeight() * 4.5f, tw = th / kRatio;
  ImGui::BeginChild("prints", ImVec2(0, th + ImGui::GetStyle().ScrollbarSize + 8), ImGuiChildFlags_None,
                    ImGuiWindowFlags_HorizontalScrollbar);
  ImDrawList* dl = ImGui::GetWindowDrawList();
  for (int i = 1; i <= n; ++i) {
    if (i > 1) ImGui::SameLine(0, 4);
    const ImVec2 a = ImGui::GetCursorScreenPos(), b(a.x + tw, a.y + th);
    ImGui::PushID(i);
    if (ImGui::InvisibleButton("p", ImVec2(tw, th)) && cur != i) {
      cur = i;
      ed_.dirty = true;
    }
    const bool hovered = ImGui::IsItemHovered();
    ImGui::PopID();
    if (!ImGui::IsRectVisible(a, b)) continue;  // 화면 밖 판본은 그림을 읽지 않는다
    const Texture& t = tex_.card(cid, i);
    if (t.id) card_image(dl, t, a, b);
    else dl->AddRectFilled(a, b, IM_COL32(60, 66, 84, 255));
    const ImU32 col = i == cur ? IM_COL32(120, 220, 120, 255) : hovered ? IM_COL32(255, 255, 255, 160) : IM_COL32(0, 0, 0, 0);
    if (i == cur || hovered) dl->AddRect(a, b, col, 0, 0, 2.0f);
    if (hovered) {
      preview_cid_ = preview_idx_cid_ = cid;
      preview_idx_ = i;
    }
  }
  if (ImGui::IsWindowAppearing()) ImGui::SetScrollX((cur - 1) * (tw + 4));  // 고른 판본이 보이게
  ImGui::EndChild();
}

void App::ed_toolbar() {
  // 1줄: 덱 고르기와 파일 조작
  ImGui::SetNextItemWidth(px(260));
  const char* cur = ed_.file >= 0 && ed_.file < static_cast<int>(decks_.size()) ? decks_[ed_.file].c_str() : wxstr(1091);
  if (ImGui::BeginCombo("##decks", cur, ImGuiComboFlags_HeightLarge)) {
    ImGui::Checkbox(wxstr(1090), &ed_.show_ai);
    ImGui::Separator();
    for (int i = 0; i < static_cast<int>(decks_.size()); ++i)
      if ((ed_.show_ai || !is_ai_deck(decks_[i]) || i == ed_.file) && row(decks_[i].c_str(), i == ed_.file)) {
        if (ed_.dirty) ed_.pending_file = i;
        else ed_load(i);
      }
    ImGui::EndCombo();
  }
  flow(wxstr(1089));
  if (ImGui::Button(wxstr(1089))) {
    if (ed_.dirty) ed_.pending_file = -1;
    else ed_new();
  }
  flow(wxstr(1082));
  if (ImGui::Button(wxstr(1082))) {
    if (ed_.file >= 0) ed_save(decks_[ed_.file]);
    else ed_.ask = "save_as";
  }
  flow(wxstr(1088));
  if (ImGui::Button(wxstr(1088))) ed_.ask = "save_as";
  flow(wxstr(1087));
  ImGui::BeginDisabled(ed_.file < 0);
  if (ImGui::Button(wxstr(1087))) ed_.ask = "delete";
  ImGui::EndDisabled();
  flow(wxstr(1705));
  if (ImGui::Button(wxstr(1705))) {
    ed_.ask = "cloud";
    ed_.cloud_delete.clear();
    deck_cloud_.send("GET");
  }
#ifndef __ANDROID__  // shortcut: 폰은 저장한 그림을 꺼낼 길이 없어 뺐다. 필요하면 공유 인텐트로
  flow(wxstr(1676));
  if (ImGui::Button(wxstr(1676))) ed_.ask = "image";
#endif
  flow(wxstr(1086));
  if (ImGui::Button(wxstr(1086))) {
    if (ed_.dirty) ed_.pending_file = -3;  // -3 = 메뉴로
    else screen_ = Screen::Menu;
  }

  // 2줄: 덱 이름·포맷·정렬·비우기
  ImGui::SetNextItemWidth(px(260));
  if (ImGui::InputText("##name", ed_.name, sizeof ed_.name)) ed_.dirty = true;
  ImGui::SameLine();
  int f = format_index(ed_.deck.format);
  ImGui::SetNextItemWidth(px(portrait() ? 115 : 140));
  if (combo("##format", &f, kFormatLabels, 3)) {
    ed_.deck.format = kFormats[f];
    ed_.pool = pool_of(ed_.deck.format);
    ed_.dirty = true;
    ed_.results_dirty = true;
    ed_validate();
  }
  // 繭の部屋 목록(덱 검사·배지·필터가 따른다)
  if (!portrait()) ImGui::SameLine();  // 세로 화면은 폭이 좁아 줄을 바꾼다
  {
    const wxtest::MayuList* cur_list = ed_mayu();
    ImGui::SetNextItemWidth(px(170));
    if (ImGui::BeginCombo("##mayu", cur_list ? cur_list->name.c_str() : wxstr(1617))) {
      if (row(wxstr(1617), !cur_list)) ed_.mayu_id.clear(), ed_validate(), ed_.results_dirty = true;
      for (const auto& l : wxtest::mayu_lists())
        if (row(l.name.c_str(), cur_list == &l)) ed_.mayu_id = l.id, ed_validate(), ed_.results_dirty = true;
      ImGui::EndCombo();
    }
    if (ImGui::IsItemHovered()) ImGui::SetTooltip("%s", wxstr(1616));
  }
  flow(wxstr(1060));
  if (ImGui::Button(wxstr(1060))) ed_sort();
  flow(wxstr(1085));
  if (ImGui::Button(wxstr(1085))) {
    ed_.deck.lrig.clear();
    ed_.deck.main.clear();
    ed_.deck.start_center = 0;
    ed_.deck.start_assists.clear();
    ed_.dirty = true;
    ed_validate();
  }
  // 내보내기: 덱 파일(PC, 저장 창)과 클립보드 글
#ifndef __ANDROID__  // shortcut: 안드로이드 저장 창은 content:// 주소를 줘서 뺐다. 폰은 글 복사로
  flow(wxstr(1688));
  if (ImGui::Button(wxstr(1688))) ed_export_file();
#endif
  flow(wxstr(1686));
  if (ImGui::Button(wxstr(1686))) {
    ImGui::SetClipboardText(ed_recipe_text().c_str());
    ed_.message = wxstr(1687);
  }
  ImGui::SameLine();
  if (ed_.dirty) ImGui::TextColored(ImVec4(1, 0.8f, 0.3f, 1), wxstr(1084));
  else if (!ed_.message.empty()) ImGui::TextDisabled("%s", ed_.message.c_str());
  if (!portrait()) ed_dialogs();
}

// 다른 이름으로 저장·삭제·저장 안 한 변경. 세로 화면에서는 툴바가 메뉴 창 안이라 편집기 창에서 따로 부른다
void App::ed_dialogs() {
  if (ed_.ask) ImGui::OpenPopup(ed_.ask);
  ed_.ask = nullptr;
  if (ImGui::BeginPopup("save_as")) {
    ImGui::TextUnformatted(wxstr(1083));
    if (ImGui::IsWindowAppearing()) ImGui::SetKeyboardFocusHere();
    const bool enter = ImGui::InputText("##file", ed_.save_as, sizeof ed_.save_as, ImGuiInputTextFlags_EnterReturnsTrue);
    if ((ImGui::Button(wxstr(1082)) || enter) && ed_save(ed_.save_as)) ImGui::CloseCurrentPopup();
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1077))) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  }
  if (ImGui::BeginPopup("delete")) {
    ImGui::Text(wxstr(1081), ed_.file >= 0 ? decks_[ed_.file].c_str() : "");
    if (ImGui::Button(wxstr(1080))) {
      std::error_code ec;
      std::filesystem::remove(wxtest::data_dir() + "/decks/" + decks_[ed_.file] + ".json", ec);
      reload_deck_list();
      if (!decks_.empty()) ed_load(0);
      else ed_new();
      ImGui::CloseCurrentPopup();
    }
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1077))) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  }
  if (ImGui::BeginPopup("cloud")) {
    ed_cloud_dialog();
    ImGui::EndPopup();
  }
  ed_image_dialog();
  // 저장 안 한 변경이 있을 때 넘어가기
  if (ed_.pending_file != -2) ImGui::OpenPopup("discard");
  if (ImGui::BeginPopupModal("discard", nullptr, ImGuiWindowFlags_AlwaysAutoResize)) {
    ImGui::TextUnformatted(wxstr(1079));
    if (ImGui::Button(wxstr(1078))) {
      const int to = ed_.pending_file;
      ed_.pending_file = -2;
      ed_.dirty = false;
      if (to == -3) screen_ = Screen::Menu;
      else if (to == -1) ed_new();
      else ed_load(to);
      ImGui::CloseCurrentPopup();
    }
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1077))) {
      ed_.pending_file = -2;
      ImGui::CloseCurrentPopup();
    }
    ImGui::EndPopup();
  }
}

// 덱 보관함: 지금 덱 올리기, 서버의 덱 목록(받기·지우기). 같은 초대 코드면 PC·폰이 같은 보관함을 본다
void App::ed_cloud_dialog() {
  const bool busy = deck_cloud_.busy();
  const std::string cur = ed_.file >= 0 && ed_.file < static_cast<int>(decks_.size()) ? decks_[ed_.file] : "";
  auto path = [](const std::string& stem) { return wxtest::data_dir() + "/decks/" + stem + ".json"; };
  ImGui::BeginDisabled(busy || cur.empty() || ed_.dirty);
  if (ImGui::Button(wxstr(1704))) {
    std::string text;
    if (wxtest::read_deck_text(path(cur), text)) deck_cloud_.send("PUT", cur, text);
    else ed_.message = wxstr(1097) + cur;
  }
  ImGui::EndDisabled();
  ImGui::SameLine();
  ImGui::BeginDisabled(busy);
  if (ImGui::Button(wxstr(1644))) deck_cloud_.send("GET");
  ImGui::EndDisabled();
  if (cur.empty() || ed_.dirty) ImGui::TextDisabled(wxstr(1703));
  if (busy) ImGui::TextDisabled(wxstr(1702));
  else if (const std::string m = deck_cloud_.message(); !m.empty()) ImGui::TextColored(ImVec4(1, 0.5f, 0.4f, 1), "%s", m.c_str());
  ImGui::Separator();
  if (!deck_cloud_.loaded()) return;
  const DeckList list = deck_cloud_.decks();
  if (list.empty()) ImGui::TextDisabled(wxstr(1701));
  ImGui::BeginChild("##cloud_list", ImVec2(px(460), px(std::min<float>(360, 44.0f * list.size() + 8))));
  for (int i = 0; i < static_cast<int>(list.size()); ++i) {
    const auto& [name, text] = list[i];
    ImGui::PushID(i);
    const bool local = std::find(decks_.begin(), decks_.end(), name) != decks_.end();
    ImGui::BeginDisabled(busy);
    if (ImGui::Button(local ? wxstr(1700) : wxstr(1669))) {
      std::string stem = name;  // 서버도 막지만 파일 이름에 못 쓰는 글자는 한 번 더 _로
      for (char& c : stem)
        if (std::strchr("\\/:*?\"<>|", c)) c = '_';
      std::ofstream f(path(stem), std::ios::binary | std::ios::trunc);
      f << text;
      if (f.close(); !f) {
        ed_.message = wxstr(1095) + stem;
      } else {
        reload_deck_list();
        if (stem == cur && !ed_.dirty)  // 열어 둔 덱을 덮었으면 다시 읽는다
          ed_load(static_cast<int>(std::find(decks_.begin(), decks_.end(), stem) - decks_.begin()));
        ed_.message = wxstr(1699) + stem + ".json";
      }
    }
    ImGui::SameLine();
    const bool armed = ed_.cloud_delete == name;
    if (ImGui::Button(armed ? wxstr(1698) : wxstr(1080))) {
      if (armed) deck_cloud_.send("DELETE", name), ed_.cloud_delete.clear();
      else ed_.cloud_delete = name;
    }
    ImGui::EndDisabled();
    ImGui::SameLine();
    ImGui::TextUnformatted(name.c_str());
    if (local) {
      ImGui::SameLine();
      ImGui::TextDisabled(wxstr(1697));
    }
    ImGui::PopID();
  }
  ImGui::EndChild();
}

// 레벨 0 루리그의 시작 자리 고르기: PC는 메뉴 항목, 세로 화면(카드 창)은 나란한 버튼
void App::ed_start_items(wx::Cid c) {
  auto item = [&](const char* label) {
    if (!portrait()) return ImGui::Selectable(label);
    flow(label);
    return ImGui::Button(label);
  };
  const wxtest::CardEntry* e = db_.entry(c);
  if (!portrait()) ImGui::TextDisabled("%s", e ? e->name.c_str() : "");
  auto& as = ed_.deck.start_assists;
  const bool in_assist = std::count(as.begin(), as.end(), c) > 0;
  if (e && (e->type & wx::TYPE_LRIG) && item(wxstr(1074))) {
    std::erase(as, c);
    ed_.deck.start_center = c;
    ed_.dirty = true;
  }
  if (e && !in_assist && as.size() < 2 && item(wxstr(1073))) {
    if (ed_.deck.start_center == c) ed_.deck.start_center = 0;
    as.push_back(c);
    ed_.dirty = true;
  }
  if ((ed_.deck.start_center == c || in_assist) && item(wxstr(1072))) {
    if (ed_.deck.start_center == c) ed_.deck.start_center = 0;
    std::erase(as, c);
    ed_.dirty = true;
  }
}

// 덱 그림 한 묶음. 우클릭 = 빼기(판본 줄을 연 카드면 닫기), 레벨 0 루리그 클릭 = 시작 루리그 메뉴
void App::ed_card_grid(const char* id, std::vector<wx::Cid>& cards, bool lrig, int per_row) {
  ImGui::PushID(id);
  const float pad = 4.0f;
  const float w = std::floor((ImGui::GetContentRegionAvail().x - pad * (per_row - 1)) / per_row);
  const float h = w * kRatio;
  const ImVec2 o = ImGui::GetCursorScreenPos();
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const int rows = std::max(1, (static_cast<int>(cards.size()) + per_row - 1) / per_row);
  // 빈 자리 배경
  dl->AddRectFilled(o, ImVec2(o.x + per_row * (w + pad) - pad, o.y + rows * (h + pad) - pad), IM_COL32(24, 28, 40, 255), 4.0f);
  int remove = -1, add = -1;
  for (size_t i = 0; i < cards.size(); ++i) {
    const wx::Cid cid = cards[i];
    const int print = ed_.deck.print_of(lrig, i);
    const ImVec2 a(o.x + (i % per_row) * (w + pad), o.y + (i / per_row) * (h + pad));
    const ImVec2 b(a.x + w, a.y + h);
    const Texture& t = tex_.card(cid, print);
    if (t.id) card_image(dl, t, a, b);
    else {
      dl->AddRectFilled(a, b, IM_COL32(60, 66, 84, 255));
      const wxtest::CardEntry* e = db_.entry(cid);
      if (e) dl->AddText(ImGui::GetFont(), ImGui::GetFontSize() * 0.7f, ImVec2(a.x + 3, a.y + 3), IM_COL32_WHITE, e->name.c_str(),
                         nullptr, w - 6);
    }
    // 시작 루리그 표시
    const bool center = lrig && cid == ed_.deck.start_center;
    const bool assist = lrig && std::count(ed_.deck.start_assists.begin(), ed_.deck.start_assists.end(), cid) > 0;
    if (center || assist) {
      dl->AddRect(a, b, center ? IM_COL32(255, 200, 60, 255) : IM_COL32(120, 200, 255, 255), 0, 0, 3.0f);
      const char* tag = center ? wxstr(1076) : wxstr(1075);
      const float fs = ImGui::GetFontSize() * 0.75f;
      const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, tag);
      dl->AddRectFilled(ImVec2(a.x, b.y - ts.y - 4), ImVec2(a.x + ts.x + 8, b.y), IM_COL32(0, 0, 0, 200));
      dl->AddText(ImGui::GetFont(), fs, ImVec2(a.x + 4, b.y - ts.y - 2), IM_COL32_WHITE, tag);
    }
    ImGui::SetCursorScreenPos(a);
    ImGui::PushID(static_cast<int>(i));
    ImGui::InvisibleButton("c", ImVec2(w, h), ImGuiButtonFlags_MouseButtonLeft | ImGuiButtonFlags_MouseButtonRight | ImGuiButtonFlags_MouseButtonMiddle);
    ed_badge(dl, a, h, cid);
    if (ImGui::IsItemHovered()) {
      preview_cid_ = preview_idx_cid_ = cid;
      preview_idx_ = print;
      preview_handle_ = 0;
      dl->AddRect(a, b, IM_COL32(255, 255, 255, 160), 0, 0, 2.0f);
    }
    if (ed_.sel == static_cast<int>(i) && ed_.sel_lrig == lrig) dl->AddRect(a, b, IM_COL32(120, 220, 120, 255), 0, 0, 3.0f);
    // 판본 줄을 열어 둔 그 카드의 우클릭은 닫기(draw_deck_editor), 나머지는 빼기
    if (ImGui::IsItemClicked(ImGuiMouseButton_Right) && !(ed_.sel == static_cast<int>(i) && ed_.sel_lrig == lrig))
      remove = static_cast<int>(i);
    // 휠 클릭: 같은 카드(같은 판본) 1장 더
    if (ImGui::IsItemClicked(ImGuiMouseButton_Middle)) add = static_cast<int>(i);
    // 왼쪽 클릭: 이 장을 골라 카드 정보 패널에서 판본을 바꾼다(레벨 0 루리그는 시작 루리그 메뉴도)
    if (ImGui::IsItemClicked(ImGuiMouseButton_Left)) {
      ed_.sel = static_cast<int>(i);
      ed_.sel_lrig = lrig;
    }
    if (lrig && ImGui::IsItemClicked(ImGuiMouseButton_Left)) {
      const wxtest::CardEntry* e = db_.entry(cid);
      if (e && e->level == 0 && (e->type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG))) {
        ed_.start_menu = cid;
        ImGui::OpenPopup("start");
      }
    }
    ImGui::PopID();
  }
  ImGui::SetCursorScreenPos(o);
  ImGui::Dummy(ImVec2(per_row * (w + pad) - pad, rows * (h + pad) - pad));
  // 시작 루리그 메뉴(레벨 0 루리그)
  if (lrig && ImGui::BeginPopup("start")) {
    ed_start_items(ed_.start_menu);
    if (ed_.dirty) ed_validate();
    ImGui::EndPopup();
  }
  ImGui::PopID();
  if (remove >= 0) ed_remove(lrig, static_cast<size_t>(remove));
  else if (add >= 0) ed_add(cards[add], ed_.deck.print_of(lrig, static_cast<size_t>(add)));
}

void App::ed_deck_area(bool solid) {
  ImGui::BeginChild("deck_area");
  int lb = 0;
  for (wx::Cid c : ed_.deck.main)
    if (const wxtest::CardEntry* e = db_.entry(c); e && e->life_burst) ++lb;
  // 글자 줄은 유리 띠 위에(배경 그림이 있으면 불투명하게)
  theme::begin_box(solid ? theme::Box::Solid : theme::Box::Glass);
  ImGui::Text(wxstr(1071), ed_.deck.lrig.size());
  ImGui::SameLine();
  ImGui::TextDisabled(wxstr(1070));
  theme::end_box();
  ed_card_grid("lrig", ed_.deck.lrig, true, 12);
  ImGui::Spacing();
  theme::begin_box(solid ? theme::Box::Solid : theme::Box::Glass);
  ImGui::Text(wxstr(1069), ed_.deck.main.size(), lb);
  theme::end_box();
  ed_card_grid("main", ed_.deck.main, false, 10);
  ImGui::Spacing();
  theme::begin_box(solid ? theme::Box::Solid : theme::Box::Glass);
  if (ed_.problems.empty()) {
    ImGui::TextColored(ImVec4(0.5f, 0.9f, 0.5f, 1), wxstr(1068), kFormatLabels[format_index(ed_.deck.format)]);
  } else {
    for (const auto& p : ed_.problems) ImGui::TextColored(ImVec4(1, 0.5f, 0.4f, 1), "· %s", p.c_str());
  }
  theme::end_box();
  ImGui::EndChild();
}

void App::ed_refresh_results() {
  ed_.results.clear();
  // 검색어: 공백으로 나눈 낱말이 모두 들어 있으면(ASCII는 대소문자 무시)
  std::vector<std::string> words;
  {
    std::string q = ed_.query, w;
    std::transform(q.begin(), q.end(), q.begin(),
                   [](char ch) { return static_cast<char>(std::tolower(static_cast<unsigned char>(ch))); });
    for (char ch : q + " ") {
      if (ch == ' ') {
        if (!w.empty()) words.push_back(w);
        w.clear();
      } else {
        w += ch;
      }
    }
  }
  const int f = ed_.pool;
  const uint32_t tbits = kTypeFilters[ed_.type].bits;
  auto in = [](int v, int lo, int hi) { return (lo < 0 || v >= lo) && (hi < 0 || v <= hi); };
  const bool leveled = ed_.level_min >= 0 || ed_.level_max >= 0;
  const bool powered = ed_.power_min >= 0 || ed_.power_max >= 0;
  ed_.fit_types = portrait() && ed_.fit && ed_.limit < 0 ? ed_lrig_types() : std::vector<uint32_t>{};
  ed_.fit_hidden = 0;
  for (const auto& e : db_.all_cards()) {
    if (tbits && !(e.type & tbits)) continue;
    if (!color_match(e.color, ed_.colors)) continue;
    // 레벨·파워 조건이 있으면 그 값이 없는 종류(아츠·스펠 등)는 뺀다
    if (leveled && (!(e.type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG | wx::TYPE_SIGNI | wx::TYPE_RESONA)) ||
                    !in(e.level, ed_.level_min, ed_.level_max)))
      continue;
    if (powered && (!(e.type & (wx::TYPE_SIGNI | wx::TYPE_RESONA)) || !in(e.power, ed_.power_min, ed_.power_max))) continue;
    if (!in(e.cost, ed_.cost_min, ed_.cost_max)) continue;
    if (!ed_.signi_class.empty() &&
        std::find(e.signi_classes.begin(), e.signi_classes.end(), ed_.signi_class) == e.signi_classes.end())
      continue;
    if (ed_.lrig_type && std::find(e.lrig_types.begin(), e.lrig_types.end(), ed_.lrig_type) == e.lrig_types.end()) continue;
    if (ed_.limit == 0 && !e.limit_cond.empty()) continue;
    if (ed_.limit > 0 &&
        std::find(e.limit_cond.begin(), e.limit_cond.end(), static_cast<uint32_t>(ed_.limit)) == e.limit_cond.end())
      continue;
    if ((ed_.life_burst == 1 && !e.life_burst) || (ed_.life_burst == 2 && e.life_burst)) continue;
    if (ed_.guard && !e.guard) continue;
    if (ed_.timing && !(e.timing & ed_.timing)) continue;
    if (ed_.mayu_filter) {
      const EditorMayuMark* m = ed_mark(e.cid);
      if (!m || (ed_.mayu_filter == 2 && !m->banned) || (ed_.mayu_filter == 3 && !m->limit) ||
          (ed_.mayu_filter == 4 && m->partners.empty()))
        continue;
    }
    if (ed_.dissona && (!ed_.dissona_set ||
                        std::find(e.setcodes.begin(), e.setcodes.end(), ed_.dissona_set) == e.setcodes.end()))
      continue;
    if (f >= 0) {
      // 포맷 FAQ: 아이콘이 붙은 카드와 같은 이름이면 이전 카드도 쓸 수 있다. 레벨 0 루리그 예외는 덱 검사가 본다
      const uint32_t bits = f == 0 ? wxtest::kFormatDiva : (wxtest::kFormatDiva | wxtest::kFormatKey);
      const bool lrig0 = (e.type & wx::TYPE_LRIG) && e.level == 0;
      if (!(e.formats & bits) && !db_.name_has_format(e.name_key(), bits) && !(lrig0 && f == 1)) continue;
    }
    bool ok = true;
    for (const auto& w : words)
      if (e.search.find(w) == std::string::npos) {
        ok = false;
        break;
      }
    if (!ok) continue;
    if (!ed_.fit_types.empty() && !e.limit_cond.empty() &&
        std::find_first_of(e.limit_cond.begin(), e.limit_cond.end(), ed_.fit_types.begin(), ed_.fit_types.end()) == e.limit_cond.end()) {
      ++ed_.fit_hidden;
      continue;
    }
    ed_.results.push_back(e.cid);
  }
  if (ed_.sort) {
    auto key = [&](wx::Cid c) {
      const wxtest::CardEntry* e = db_.entry(c);
      return ed_.sort == 1 ? e->level : ed_.sort == 2 ? e->power : e->cost;
    };
    if (ed_.sort == 4)
      std::stable_sort(ed_.results.begin(), ed_.results.end(),
                       [&](wx::Cid a, wx::Cid b) { return db_.entry(a)->name < db_.entry(b)->name; });
    else
      std::stable_sort(ed_.results.begin(), ed_.results.end(), [&](wx::Cid a, wx::Cid b) { return key(a) < key(b); });
  }
  ed_.results_dirty = false;
}

// 필터 선택지: 시그니 클래스·루리그 타입 목록, 스크립트가 있는 cid
void App::ed_build_lists() {
  ed_.lists_ready = true;
  std::set<std::string> classes;
  std::map<uint32_t, std::string> types;
  for (const auto& e : db_.all_cards()) {
    for (const auto& c : e.signi_classes) classes.insert(c);
    for (uint32_t t : e.lrig_types) types[t] = db_.lrig_type_name(t);
  }
  ed_.class_list.assign(classes.begin(), classes.end());
  ed_.lrig_type_list.assign(types.begin(), types.end());
  std::sort(ed_.lrig_type_list.begin(), ed_.lrig_type_list.end(),
            [](const auto& a, const auto& b) { return a.second < b.second; });
  ed_.dissona_set = db_.class_id(wxtest::CardDb::kClassSet, "//ディソナ");
}

namespace {
// 「최소~최대」 숫자 칸 두 개. -1 = 제한 없음(빈 칸으로 보인다)
// 상세 필터 한 줄의 이름표: 왼쪽에 작은 태그, 칸은 col_w부터(모든 줄이 같은 자리에서 시작한다)
void filter_label(const char* label, float col_w) {
  const ImVec2 p = ImGui::GetCursorScreenPos();
  const float fh = ImGui::GetFrameHeight(), th = ImGui::GetFontSize() + 2 * theme::unit();
  theme::tag(ImGui::GetWindowDrawList(), ImVec2(p.x, p.y + (fh - th) / 2), label, th);
  ImGui::Dummy(ImVec2(col_w, fh));
  ImGui::SameLine(0, 0);
}

bool range_input(const char* label, int& lo, int& hi, float col_w, float box_w) {
  bool changed = false;
  ImGui::PushID(label);
  filter_label(label, col_w);
  auto one = [&](const char* id, int& v) {
    char buf[16] = "";
    if (v >= 0) std::snprintf(buf, sizeof buf, "%d", v);
    ImGui::SetNextItemWidth(box_w);
    if (ImGui::InputTextWithHint(id, "-", buf, sizeof buf, ImGuiInputTextFlags_CharsDecimal)) {
      v = buf[0] ? std::atoi(buf) : -1;
      changed = true;
    }
  };
  one("##lo", lo);
  ImGui::SameLine();
  ImGui::TextUnformatted("~");
  ImGui::SameLine();
  one("##hi", hi);
  ImGui::PopID();
  return changed;
}
}  // namespace

bool App::icon_toggle(const char* id, std::initializer_list<const char*> tokens, bool on, const char* tip, const char* fallback) {
  const float u = theme::unit(), h = ImGui::GetFrameHeight() * 1.15f, ih = h - 8 * u;
  // 아이콘 그림(없으면 fallback 글자)
  std::vector<const Texture*> pics;
  for (const char* t : tokens)
    if (const auto segs = icons_.split(t); segs.size() == 1 && !segs[0].image.empty())
      if (const Texture& tx = tex_.path(segs[0].image); tx.id) pics.push_back(&tx);
  float w = 8 * u;
  for (size_t i = 0; i < pics.size(); ++i) w += ih * pics[i]->w / pics[i]->h * (i + 1 < pics.size() ? 0.55f : 1.0f);
  if (pics.empty()) w += ImGui::CalcTextSize(fallback).x + 8 * u;
  const bool pressed = ImGui::InvisibleButton(id, ImVec2(std::max(w, h), h));
  const bool hovered = ImGui::IsItemHovered();
  const ImVec2 a = ImGui::GetItemRectMin(), b = ImGui::GetItemRectMax();
  ImDrawList* dl = ImGui::GetWindowDrawList();
  theme::chamfer(dl, a, b, 5 * u, on ? theme::hi(0.22f) : theme::glass(hovered ? 0.12f : 0.05f),
                 on ? theme::hi(0.95f) : theme::line(hovered ? 0.5f : 0.22f), on ? 1.6f : 1.0f);
  const ImU32 tint = on ? IM_COL32_WHITE : IM_COL32(255, 255, 255, hovered ? 150 : 85);
  float x = a.x + (b.x - a.x - w) / 2 + 4 * u;
  for (size_t i = 0; i < pics.size(); ++i) {
    const float iw = ih * pics[i]->w / pics[i]->h;
    dl->AddImage(pics[i]->id, ImVec2(x, a.y + 4 * u), ImVec2(x + iw, a.y + 4 * u + ih), ImVec2(0, 0), ImVec2(1, 1), tint);
    x += iw * (i + 1 < pics.size() ? 0.55f : 1.0f);
  }
  if (pics.empty())
    dl->AddText(ImVec2(x + 4 * u, (a.y + b.y - ImGui::GetFontSize()) / 2), on ? IM_COL32_WHITE : IM_COL32(200, 205, 215, 150), fallback);
  if (item_hovered() && tip && *tip) ImGui::SetTooltip("%s", tip);
  return pressed;
}

void App::ed_search_panel() {
  if (!ed_.lists_ready && db_.is_open()) ed_build_lists();
  if (ed_.results_dirty) ed_refresh_results();
  ed_query_box();
  ed_filters();
  if (ed_.results_dirty) ed_refresh_results();
  ed_result_list();
}

// 검색창: 오른쪽 끝 안에 결과 수, 옆에 지우기(×). 입력을 시작했으면 true
bool App::ed_query_box() {
  const float u = theme::unit();
  bool& dirty = ed_.results_dirty;
  bool started = false;
  {
    const float clear_w = ImGui::GetFrameHeight();
    ImGui::SetNextItemWidth(ImGui::GetContentRegionAvail().x - clear_w - ImGui::GetStyle().ItemSpacing.x);
    if (ImGui::InputTextWithHint("##q", wxstr(1067), ed_.query, sizeof ed_.query)) dirty = true;
    ed_.query_active = ImGui::IsItemActive();
    started = ImGui::IsItemActivated();
    const ImVec2 qa = ImGui::GetItemRectMin(), qb = ImGui::GetItemRectMax();
    char count[32];
    std::snprintf(count, sizeof count, wxstr(1590), ed_.results.size());
    const ImVec2 cs = ImGui::CalcTextSize(count);
    ImGui::GetWindowDrawList()->AddText(ImVec2(qb.x - cs.x - 8 * u, (qa.y + qb.y - cs.y) / 2),
                                        ImGui::GetColorU32(ImGuiCol_TextDisabled), count);
    ImGui::SameLine();
    ImGui::BeginDisabled(!ed_.query[0]);
    if (ImGui::Button("×##clear", ImVec2(clear_w, 0))) {
      ed_.query[0] = 0;
      dirty = true;
    }
    ImGui::EndDisabled();
  }
  return started;
}

void App::ed_color_toggles() {
  const float u = theme::unit();
  bool& dirty = ed_.results_dirty;
  // 색: 아이콘 토글. 무색·다색은 따로(다색은 아이콘 두 개를 겹쳐서)
  {
    static const char* kIcons[] = {"《白》", "《赤》", "《青》", "《緑》", "《黒》"};
    for (size_t i = 0; i < std::size(kColors); ++i) {
      ImGui::PushID(static_cast<int>(i));
      if (icon_toggle("color", {kIcons[i]}, ed_.colors & kColors[i].bit, kColors[i].label, kColors[i].label)) {
        ed_.colors ^= kColors[i].bit;
        dirty = true;
      }
      ImGui::PopID();
      ImGui::SameLine(0, 3 * u);
    }
    ImGui::SameLine(0, 8 * u);
    if (icon_toggle("colorless", {"《無》"}, ed_.colors & kFilterColorless, wxstr(1058), wxstr(1059))) {
      ed_.colors ^= kFilterColorless;
      dirty = true;
    }
    ImGui::SameLine(0, 3 * u);
    if (icon_toggle("multi", {"《赤》", "《青》"}, ed_.colors & kFilterMulti, wxstr(1056), wxstr(1057))) {
      ed_.colors ^= kFilterMulti;
      dirty = true;
    }
  }
}

int App::ed_detail_count() const {
  return (ed_.level_min >= 0 || ed_.level_max >= 0) + (ed_.power_min >= 0 || ed_.power_max >= 0) +
         (ed_.cost_min >= 0 || ed_.cost_max >= 0) + !ed_.signi_class.empty() + (ed_.lrig_type != 0) + (ed_.limit >= 0) +
         (ed_.life_burst != 0) + ed_.guard + (ed_.timing != 0) + ed_.dissona + (ed_.mayu_filter != 0);
}

void App::ed_reset_filters() {
  ed_.type = ed_.colors = ed_.life_burst = ed_.sort = 0;
  ed_.level_min = ed_.level_max = ed_.power_min = ed_.power_max = ed_.cost_min = ed_.cost_max = -1;
  ed_.signi_class.clear();
  ed_.lrig_type = 0;
  ed_.limit = -1;
  ed_.guard = ed_.dissona = false;
  ed_.timing = 0;
  ed_.mayu_filter = 0;
  ed_.results_dirty = true;
}

// 종류·정렬·색·포맷·상세 필터. 세로 화면은 종류·라이프 버스트·타이밍을 눌러 켜는 버튼으로, 초기화는 창 맨 아래에(ed_find)
void App::ed_filters() {
  const float u = theme::unit();
  const bool phone = portrait();
  bool& dirty = ed_.results_dirty;
  if (phone) {
    for (int i = 1; i < static_cast<int>(std::size(kTypeFilters)); ++i) {
      if (i > 1) flow(kTypeFilters[i].label);
      if (chip(kTypeFilters[i].label, ed_.type == i)) {
        ed_.type = ed_.type == i ? 0 : i;
        dirty = true;
      }
    }
  } else {
    ImGui::SetNextItemWidth(px(150));
    const char* labels[std::size(kTypeFilters)];
    for (size_t i = 0; i < std::size(kTypeFilters); ++i) labels[i] = kTypeFilters[i].label;
    if (combo(wxstr(1066), &ed_.type, labels, static_cast<int>(std::size(kTypeFilters)))) dirty = true;
    ImGui::SameLine();
  }
  ImGui::SetNextItemWidth(px(110));
  const char* sorts[] = {wxstr(1065), wxstr(1064), wxstr(1063), wxstr(1062), wxstr(1061)};
  if (combo(wxstr(1060), &ed_.sort, sorts, 5)) dirty = true;
  if (phone) ImGui::SameLine();  // 포맷과 한 줄에, 색은 그 아래
  else ed_color_toggles();
  // 켜진 조건 수(상세 필터 안 / 전체)
  const int detail = ed_detail_count();
  const int active = detail + (ed_.type != 0) + (ed_.colors != 0);
  // 포맷: 그 포맷에서 쓸 수 있는 카드만(유프로의 금지 목록 필터처럼). 덱 포맷과 따로 바꿀 수 있다
  {
    const char* fl[] = {wxstr(1043), kFormatLabels[0], kFormatLabels[1]};
    int sel = ed_.pool + 1;
    ImGui::SetNextItemWidth(px(phone ? 110 : 150));
    if (combo(wxstr(1055), &sel, fl, 3)) {
      ed_.pool = sel - 1;
      dirty = true;
    }
    if (item_hovered()) ImGui::SetTooltip(wxstr(1054));
  }
  if (phone) ed_color_toggles();
  // 필터 초기화(켜진 조건 수). 상세 필터를 접어 둬도 보이게 이 줄 오른쪽에
  if (!phone) {
    char reset[64];
    std::snprintf(reset, sizeof reset, "%s (%d)###reset", wxstr(1031), active);
    const float rw = ImGui::CalcTextSize(reset, std::strstr(reset, "###")).x + ImGui::GetStyle().FramePadding.x * 2;
    ImGui::SameLine(ImGui::GetContentRegionMax().x - rw);
    ImGui::BeginDisabled(active == 0);
    if (ImGui::Button(reset)) ed_reset_filters();
    ImGui::EndDisabled();
  }

  const std::string head = detail ? std::string(wxstr(1051)) + "  (" + std::to_string(detail) + ")###detail"
                                  : std::string(wxstr(1051)) + "###detail";
  if (phone || ImGui::CollapsingHeader(head.c_str())) {
    // 이름표 칸 폭: 가장 긴 이름표에 맞춘다
    const char* names[] = {wxstr(1050), wxstr(1049), wxstr(1048), wxstr(1046), wxstr(1045), wxstr(1044), wxstr(1040), wxstr(1035), wxstr(1589), wxstr(1616)};
    float col_w = 0;
    for (const char* n : names) col_w = std::max(col_w, theme::tag_width(n, ImGui::GetFontSize() + 2 * u));
    col_w += 8 * u;
    dirty |= range_input(wxstr(1050), ed_.level_min, ed_.level_max, col_w, px(70));
    dirty |= range_input(wxstr(1049), ed_.power_min, ed_.power_max, col_w, px(70));
    dirty |= range_input(wxstr(1048), ed_.cost_min, ed_.cost_max, col_w, px(70));
    if (item_hovered()) ImGui::SetTooltip(wxstr(1047));

    // 시그니 클래스
    filter_label(wxstr(1046), col_w);
    ImGui::SetNextItemWidth(-1);
    if (ImGui::BeginCombo("##class", ed_.signi_class.empty() ? wxstr(1043) : ed_.signi_class.c_str(), ImGuiComboFlags_HeightLarge)) {
      if (row(wxstr(1043), ed_.signi_class.empty())) ed_.signi_class.clear(), dirty = true;
      for (const auto& c : ed_.class_list)
        if (row(c.c_str(), c == ed_.signi_class)) ed_.signi_class = c, dirty = true;
      ImGui::EndCombo();
    }
    // 루리그 타입·한정 조건
    auto type_name = [&](uint32_t id) -> std::string {
      for (const auto& [t, n] : ed_.lrig_type_list)
        if (t == id) return n;
      return "?";
    };
    filter_label(wxstr(1045), col_w);
    ImGui::SetNextItemWidth(-1);
    if (ImGui::BeginCombo("##ltype", ed_.lrig_type ? type_name(ed_.lrig_type).c_str() : wxstr(1043), ImGuiComboFlags_HeightLarge)) {
      if (row(wxstr(1043), ed_.lrig_type == 0)) ed_.lrig_type = 0, dirty = true;
      for (const auto& [t, n] : ed_.lrig_type_list)
        if (row(n.c_str(), t == ed_.lrig_type)) ed_.lrig_type = t, dirty = true;
      ImGui::EndCombo();
    }
    filter_label(wxstr(1044), col_w);
    ImGui::SetNextItemWidth(-1);
    const std::string lim = ed_.limit < 0 ? wxstr(1043) : ed_.limit == 0 ? wxstr(1042) : type_name(static_cast<uint32_t>(ed_.limit)) + wxstr(1041);
    if (ImGui::BeginCombo("##limit", lim.c_str(), ImGuiComboFlags_HeightLarge)) {
      if (row(wxstr(1043), ed_.limit < 0)) ed_.limit = -1, dirty = true;
      if (row(wxstr(1042), ed_.limit == 0)) ed_.limit = 0, dirty = true;
      for (const auto& [t, n] : ed_.lrig_type_list)
        if (row((n + wxstr(1041)).c_str(), static_cast<int64_t>(t) == ed_.limit)) ed_.limit = t, dirty = true;
      ImGui::EndCombo();
    }
    // 라이프 버스트·가드
    filter_label(wxstr(1040), col_w);
    if (phone) {
      for (int i = 1; i <= 2; ++i) {
        if (chip(wxstr(i == 1 ? 1038 : 1037), ed_.life_burst == i)) {
          ed_.life_burst = ed_.life_burst == i ? 0 : i;
          dirty = true;
        }
        ImGui::SameLine();
      }
      ImGui::SameLine(0, 24 * u);
      if (chip(wxstr(1036), ed_.guard)) {
        ed_.guard = !ed_.guard;
        dirty = true;
      }
    } else {
      dirty |= ImGui::RadioButton(wxstr(1039), &ed_.life_burst, 0);
      ImGui::SameLine();
      dirty |= ImGui::RadioButton(wxstr(1038), &ed_.life_burst, 1);
      ImGui::SameLine();
      dirty |= ImGui::RadioButton(wxstr(1037), &ed_.life_burst, 2);
      ImGui::SameLine();
      dirty |= ImGui::Checkbox(wxstr(1036), &ed_.guard);
    }
    // 사용 타이밍(아츠·스펠·【起】)
    filter_label(wxstr(1035), col_w);
    const struct {
      uint32_t bit;
      const char* label;
    } timings[] = {{1u << 0, wxstr(1034)}, {1u << 1, wxstr(1033)}, {1u << 2, wxstr(1032)}};
    for (const auto& t : timings) {
      bool on = (ed_.timing & t.bit) != 0;
      if (phone ? chip(t.label, on) : ImGui::Checkbox(t.label, &on)) {
        ed_.timing ^= t.bit;
        dirty = true;
      }
      ImGui::SameLine();
    }
    ImGui::NewLine();
    // 디소나(카드군): 디소나 아이콘 토글
    filter_label(wxstr(1589), col_w);
    if (icon_toggle("dissona", {"《ディソナアイコン》"}, ed_.dissona, wxstr(1589), wxstr(1589))) {
      ed_.dissona = !ed_.dissona;
      dirty = true;
    }
    // 繭の部屋(툴바에서 고른 목록, 덱 포맷 칸)
    filter_label(wxstr(1616), col_w);
    ImGui::SetNextItemWidth(-1);
    const char* mf[] = {wxstr(1043), wxstr(1623), wxstr(1620), wxstr(1624), wxstr(1625)};
    if (combo("##mayu_filter", &ed_.mayu_filter, mf, 5)) dirty = true;
  }
}

void App::ed_result_list() {
  ImGui::TextDisabled("%s", wxstr(1591));
  ImGui::Separator();

  bool open_picker = false;
  ImGui::BeginChild("results");
  const float row_h = 64.0f;
  ImGuiListClipper clip;
  clip.Begin(static_cast<int>(ed_.results.size()), row_h);
  while (clip.Step()) {
    for (int i = clip.DisplayStart; i < clip.DisplayEnd; ++i) {
      const wx::Cid cid = ed_.results[i];
      const wxtest::CardEntry* e = db_.entry(cid);
      if (!e) continue;
      ImGui::PushID(static_cast<int>(cid));
      const ImVec2 a = ImGui::GetCursorScreenPos();
      ImGui::Selectable("##row", false, ImGuiSelectableFlags_AllowDoubleClick, ImVec2(0, row_h - 4));
      const bool hovered = ImGui::IsItemHovered();
      if (hovered) {
        preview_cid_ = cid;
        preview_idx_cid_ = 0;  // 검색 결과는 기본 그림
        preview_handle_ = 0;
      }
      if ((hovered && ImGui::IsMouseDoubleClicked(ImGuiMouseButton_Left)) || ImGui::IsItemClicked(ImGuiMouseButton_Right))
        ed_add(cid);
      if (ImGui::IsItemClicked(ImGuiMouseButton_Middle) && db_.print_count(cid) > 1) {
        ed_.pick_cid = cid;
        open_picker = true;
      }
      ImDrawList* dl = ImGui::GetWindowDrawList();
      const float th = row_h - 6, tw = th / kRatio;
      const Texture& t = tex_.card(cid);
      if (t.id) card_image(dl, t, ImVec2(a.x + 2, a.y + 1), ImVec2(a.x + 2 + tw, a.y + 1 + th));
      else dl->AddRectFilled(ImVec2(a.x + 2, a.y + 1), ImVec2(a.x + 2 + tw, a.y + 1 + th), IM_COL32(60, 66, 84, 255));
      ed_badge(dl, ImVec2(a.x + 2, a.y + 1), th, cid);
      const float tx = a.x + tw + 10;
      dl->AddText(ImVec2(tx, a.y + 4), IM_COL32_WHITE, e->name.c_str());
      std::string line = type_label(e->type) + "  " + color_label(e->color);
      if (e->type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG | wx::TYPE_SIGNI | wx::TYPE_RESONA))
        line += "  Lv" + std::to_string(e->level);
      if (e->type & (wx::TYPE_SIGNI | wx::TYPE_RESONA)) line += "  " + std::to_string(e->power);
      if (e->type & wx::TYPE_LRIG) line += wxstr(1029) + std::to_string(e->limit);
      if (e->life_burst) line += "  LB";
      dl->AddText(ImVec2(tx, a.y + 4 + ImGui::GetFontSize() + 2), IM_COL32(150, 158, 180, 255), line.c_str());
      // 코드번호(cid)는 설정에서 켰을 때만
      std::string tag = show_cid_ ? "[" + std::to_string(e->cid) + "]" : std::string();
      if (const int n = db_.print_count(cid); n > 1) {
        std::string prints = wxstr(1028);  // 「  일러 」
        if (tag.empty()) prints.erase(0, prints.find_first_not_of(' '));
        tag += prints + std::to_string(n) + wxstr(1027);
      }
      dl->AddText(ImVec2(tx, a.y + 4 + (ImGui::GetFontSize() + 2) * 2), IM_COL32(110, 118, 140, 255), tag.c_str());
      ImGui::PopID();
    }
  }
  ImGui::EndChild();
  if (open_picker) ImGui::OpenPopup("print_picker");
  ed_print_picker();
}

// 판본 목록 팝업. 왼쪽 클릭 = 그 판본으로 한 장 넣기(팝업은 열어 둔다), 바깥 클릭·Esc = 닫기
void App::ed_print_picker() {
  if (!ImGui::BeginPopup("print_picker")) return;
  const wx::Cid cid = ed_.pick_cid;
  const wxtest::CardEntry* e = db_.entry(cid);
  const int n = db_.print_count(cid);
  ImGui::TextUnformatted(e ? e->name.c_str() : "");
  ImGui::SameLine();
  ImGui::TextDisabled(wxstr(1026), n);
  const float th = ImGui::GetTextLineHeight() * 9.0f, tw = th / kRatio;
  const int per_row = std::clamp(n, 1, 6);
  ImDrawList* dl = ImGui::GetWindowDrawList();
  for (int i = 1; i <= n; ++i) {
    if ((i - 1) % per_row) ImGui::SameLine(0, 4);
    const ImVec2 a = ImGui::GetCursorScreenPos(), b(a.x + tw, a.y + th);
    ImGui::PushID(i);
    if (ImGui::InvisibleButton("p", ImVec2(tw, th))) ed_add(cid, i);
    const bool hovered = ImGui::IsItemHovered();
    ImGui::PopID();
    const Texture& t = tex_.card(cid, i);
    if (t.id) card_image(dl, t, a, b);
    else dl->AddRectFilled(a, b, IM_COL32(60, 66, 84, 255));
    const std::string num = std::to_string(i);
    dl->AddRectFilled(a, ImVec2(a.x + ImGui::CalcTextSize(num.c_str()).x + 8, a.y + ImGui::GetTextLineHeight() + 4),
                      IM_COL32(0, 0, 0, 200));
    dl->AddText(ImVec2(a.x + 4, a.y + 2), IM_COL32_WHITE, num.c_str());
    if (hovered) {
      dl->AddRect(a, b, IM_COL32(255, 255, 255, 160), 0, 0, 2.0f);
      preview_cid_ = preview_idx_cid_ = cid;
      preview_idx_ = i;
      preview_handle_ = 0;
    }
  }
  ImGui::EndPopup();
}

const wxtest::MayuList* App::ed_mayu() {
  if (!ed_.mayu_set) {
    ed_.mayu_set = true;
    if (const wxtest::MayuList* m = wxtest::default_mayu_list()) ed_.mayu_id = m->id;
  }
  for (const auto& l : wxtest::mayu_lists())
    if (l.id == ed_.mayu_id) return &l;
  return nullptr;
}

// 덱 포맷 기준(유프로처럼 고른 목록의 그 포맷 칸). 목록·포맷이 바뀌면 다시 만든다
const EditorMayuMark* App::ed_mark(wx::Cid cid) {
  const std::string key = ed_.mayu_id + "|" + ed_.deck.format;
  if (key != ed_.mayu_marks_key) {
    ed_.mayu_marks_key = key;
    ed_.mayu_marks.clear();
    auto name_key = [&](wx::Cid c) {
      const wxtest::CardEntry* e = db_.entry(c);
      return e ? e->name_key() : c;
    };
    if (const wxtest::MayuList* m = ed_mayu())
      for (const auto& [name, f] : m->formats) {
        if (name != ed_.deck.format) continue;
        for (wx::Cid c : f.banned) ed_.mayu_marks[name_key(c)].banned = true;
        for (const auto& [c, n] : f.limit) ed_.mayu_marks[name_key(c)].limit = n;
        for (const auto& [x, y] : f.exclusive) {
          ed_.mayu_marks[name_key(x)].partners.push_back(name_key(y));
          ed_.mayu_marks[name_key(y)].partners.push_back(name_key(x));
        }
      }
  }
  const wxtest::CardEntry* e = db_.entry(cid);
  auto it = ed_.mayu_marks.find(e ? e->name_key() : cid);
  return it == ed_.mayu_marks.end() ? nullptr : &it->second;
}

// 카드 그림 왼쪽 위에 「禁」「N」「同」. 그림에 마우스가 있으면 내용을 툴팁으로
void App::ed_badge(ImDrawList* dl, ImVec2 a, float h, wx::Cid cid) {
  const EditorMayuMark* m = ed_mark(cid);
  if (!m) return;
  const float s = std::max(14.0f, h * 0.16f), fs = s * 0.8f;
  float x = a.x;
  auto badge = [&](const std::string& text, ImU32 col) {
    dl->AddRectFilled(ImVec2(x, a.y), ImVec2(x + s, a.y + s), col, 3.0f);
    const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, text.c_str());
    dl->AddText(ImGui::GetFont(), fs, ImVec2(x + (s - ts.x) / 2, a.y + (s - ts.y) / 2), IM_COL32_WHITE, text.c_str());
    x += s + 2;
  };
  if (m->banned) badge("禁", IM_COL32(200, 40, 40, 235));
  if (m->limit) badge(std::to_string(m->limit), IM_COL32(230, 140, 20, 235));
  if (!m->partners.empty()) badge("同", IM_COL32(140, 70, 200, 235));
  if (!ImGui::IsItemHovered()) return;
  std::string tip;
  char buf[256];
  if (m->banned) tip += wxstr(1620);
  if (m->limit) {
    std::snprintf(buf, sizeof buf, wxstr(1621), m->limit);
    tip += (tip.empty() ? "" : "\n") + std::string(buf);
  }
  if (!m->partners.empty()) {
    std::string names;
    for (wx::Cid p : m->partners) {
      const wxtest::CardEntry* e = db_.entry(p);
      names += (names.empty() ? "" : ", ") + (e ? e->name : std::to_string(p));
    }
    std::snprintf(buf, sizeof buf, wxstr(1622), names.c_str());
    tip += (tip.empty() ? "" : "\n") + std::string(buf);
  }
  ImGui::SetTooltip("%s", tip.c_str());
}

// 덱 검사: formats/<포맷>.lua
void App::ed_validate() {
  const wxtest::DeckCheck r = wxtest::check_deck(db_, ed_.deck, ed_mayu());
  ed_.problems = r.problems;
  if (!r.error.empty()) ed_.problems.insert(ed_.problems.begin(), wxstr(1025) + r.error);
}

}  // namespace wxframe
