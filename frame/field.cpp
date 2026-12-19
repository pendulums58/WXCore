// 장 화면. 원근 없는 평면 2D. 아래가 나, 위가 상대(내 쪽 배치를 180도 돌린 것).
// 길이는 세로 카드 폭 cw 단위로 잡고 창 크기에 맞춘다.
//
// 공식 플레이시트 배치를 따른다.
//   내 쪽(가운데 줄에서 아래로)     x: -4.5   -3.0   -1.5    0    1.5    3.0    4.2
//     시그니 줄                        에나   체크   시그니 좌·중앙·우   덱    트래시
//     루리그 줄                         ↓     키     어시·센터·어시      루리그 덱·루리그 트래시
//     라이프 줄                         ↓            라이프 클로스(가로로 겹침)   제외
//     패                         (에나는 가로 카드를 세로로 겹쳐 세 줄에 걸친다)
// 상대 쪽은 x·y를 뒤집으므로 상대 시그니 좌가 내 시그니 우의 정면에 온다(존 레지스트리의 정면 링크와 같다).
#include <imgui.h>

#include <algorithm>
#include <cfloat>
#include <cctype>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <string>
#include <tuple>

#include "view.h"

#include "strings.h"
namespace wxframe {

namespace {

constexpr float kRatio = 88.0f / 63.0f;  // 카드 세로/가로
constexpr float kSlot = 1.4f;            // 장 칸 한 변(cw 단위). 다운한 카드도 들어간다
constexpr float kLife = 0.8f;            // 라이프 줄 높이
constexpr float kGap = 0.08f;
constexpr float kOppHand = 0.55f;        // 상대 패 카드 크기
constexpr float kBar = 36.0f;            // 가운데 줄 높이(px)

const ImU32 kSlotLine = IM_COL32(90, 100, 130, 170);
const ImU32 kSlotFill = IM_COL32(28, 32, 44, 220);
const ImU32 kGateFill = IM_COL32(72, 40, 104, 220);
const ImU32 kPick = IM_COL32(255, 160, 40, 255);
const ImU32 kText = IM_COL32(220, 224, 235, 255);
const ImU32 kFaint = IM_COL32(120, 128, 150, 255);
const ImVec4 kSelectGlow(0.27f, 0.59f, 1.0f, 1.0f);  // 고를 수 있는 카드
const ImVec4 kActGlow(0.30f, 0.90f, 0.45f, 1.0f);    // 행동할 수 있는 카드
const ImVec4 kZoneGlow(1.0f, 0.85f, 0.25f, 1.0f);    // 고를 수 있는 존

// 깜박이는 테두리 색
ImU32 glow(ImVec4 c) {
  c.w = 0.55f + 0.45f * std::sin(static_cast<float>(ImGui::GetTime()) * 5);
  return ImGui::GetColorU32(c);
}

constexpr float kHalfPi = 1.5707963f;

// 왼쪽 위부터 시계 방향 네 점. rot이면 가운데 기준 시계 방향 90도
void quad(ImVec2 c, float w, float h, bool rot, ImVec2 out[4]) {
  const ImVec2 p[4] = {{-w / 2, -h / 2}, {w / 2, -h / 2}, {w / 2, h / 2}, {-w / 2, h / 2}};
  for (int i = 0; i < 4; ++i) out[i] = rot ? ImVec2(c.x - p[i].y, c.y + p[i].x) : ImVec2(c.x + p[i].x, c.y + p[i].y);
}

// 가운데 기준 시계 방향 ang(라디안)만큼 돌린 네 점(날아가는 카드)
void quad_angle(ImVec2 c, float w, float h, float ang, ImVec2 out[4]) {
  const ImVec2 p[4] = {{-w / 2, -h / 2}, {w / 2, -h / 2}, {w / 2, h / 2}, {-w / 2, h / 2}};
  const float cs = std::cos(ang), sn = std::sin(ang);
  for (int i = 0; i < 4; ++i) out[i] = ImVec2(c.x + p[i].x * cs - p[i].y * sn, c.y + p[i].x * sn + p[i].y * cs);
}

void text_center(ImDrawList* dl, float size, ImVec2 c, ImU32 col, const std::string& s) {
  ImFont* f = ImGui::GetFont();
  const ImVec2 ts = f->CalcTextSizeA(size, FLT_MAX, 0, s.c_str());
  dl->AddText(f, size, ImVec2(c.x - ts.x / 2, c.y - ts.y / 2), col, s.c_str());
}

// 폭 max_w 안에 들어가게 줄인 글자 크기
float fit_size(float size, const std::string& s, float max_w) {
  const float w = ImGui::GetFont()->CalcTextSizeA(size, FLT_MAX, 0, s.c_str()).x;
  return w > max_w ? size * max_w / w : size;
}

// 둥근 배경 위 글자
void badge(ImDrawList* dl, float size, ImVec2 c, ImU32 bg, const std::string& s) {
  const ImVec2 ts = ImGui::GetFont()->CalcTextSizeA(size, FLT_MAX, 0, s.c_str());
  const float px = size * 0.35f, py = size * 0.1f;
  dl->AddRectFilled(ImVec2(c.x - ts.x / 2 - px, c.y - ts.y / 2 - py), ImVec2(c.x + ts.x / 2 + px, c.y + ts.y / 2 + py), bg,
                    size * 0.4f);
  text_center(dl, size, c, kText, s);
}

void slot_rect(ImDrawList* dl, ImVec2 c, ImVec2 size, ImU32 fill) {
  const ImVec2 a(c.x - size.x / 2, c.y - size.y / 2), b(c.x + size.x / 2, c.y + size.y / 2);
  dl->AddRectFilled(a, b, fill, 6.0f);
  dl->AddRect(a, b, kSlotLine, 6.0f, 0, 1.5f);
}

}  // namespace

void App::glow_rect(ImVec2 a, ImVec2 b, bool select) {
  ImGui::GetWindowDrawList()->AddRect(a, b, glow(select ? kSelectGlow : kActGlow), 6.0f, 0, 3.0f);
}

void App::toggle_pick(uint32_t handle) {
  auto it = std::find(picks_.begin(), picks_.end(), handle);
  if (it != picks_.end()) {
    picks_.erase(it);
    return;
  }
  // 최대 장수를 넘게 고르지 못한다. 1장까지면 새로 누른 카드로 바꾼다
  const auto& r = game_.request();
  const size_t max = r ? r->max : 0;
  if (max == 1)
    picks_.clear();
  else if (picks_.size() >= max)
    return;
  picks_.push_back(handle);
}

void App::click_pick(uint32_t handle) {
  const uint32_t serial = game_.request_serial();
  if (ImGui::GetIO().MouseClickedLastCount[0] == 2) {
    // 첫 클릭으로 앞 요청이 끝났으면 둘째 클릭을 새 요청에 쓰지 않는다
    if (click_serial_ != serial) return;
    if (click_handle_ == handle && click_added_) {
      confirm_requested_ = true;
      return;
    }
  }
  toggle_pick(handle);
  click_handle_ = handle;
  click_serial_ = serial;
  click_added_ = std::find(picks_.begin(), picks_.end(), handle) != picks_.end();
}

std::vector<ReqOption> App::card_actions(uint32_t handle) const {
  std::vector<ReqOption> out;
  const auto& r = game_.request();
  if (!r || !mine(*r) || r->type != WX_REQ_SELECT_ACTION || !handle) return out;
  const uint32_t want = handle == kPlayerAbility ? 0 : handle;
  for (const auto& o : r->options)
    if (o.handle == want && (want || o.kind == WX_ACT_ABILITY)) out.push_back(o);
  return out;
}

std::vector<ReqOption> App::ability_options(uint32_t handle) {
  std::vector<ReqOption> out;
  for (const auto& o : card_actions(handle))
    if (o.kind == WX_ACT_ABILITY) out.push_back(o);
  const auto& r = game_.request();
  if (handle == kPlayerAbility || !r || !mine(*r) || r->type != WX_REQ_SELECT_ACTION || !shown_on_field(handle)) return out;
  const wx_card_info me = game_.card(viewer_, handle);
  const std::string& zone = game_.zones()[me.zone].name;
  if (!me.known || me.controller != viewer_ || zone == "hand" || zone == "life_cloth" || zone == "check") return out;
  // 설명 번호 = 문장이 적힌 카드의 cid * 32 + 줄
  for (const auto& o : r->options)
    if (o.kind == WX_ACT_ABILITY && o.handle && o.handle != handle && o.desc / 32 == me.cid &&
        game_.card(viewer_, o.handle).cid != me.cid)
      out.push_back(o);
  return out;
}

int App::zone_choice(int zone) const {
  const auto& r = game_.request();
  if (!r || !mine(*r) || r->type != WX_REQ_SELECT_OPTION || r->hint != WX_HINT_ZONE) return -1;
  for (const auto& o : r->options)
    if (static_cast<int>(o.value) == zone) return zone;
  return -1;
}

// 더미에서 고른 카드로 행동하면 창은 할 일을 다 했다. 남아 있으면 다음에 고를 것(에나·대상·존)을 가린다
void App::close_piles(uint32_t handle) {
  const wx_card_info c = game_.card(viewer_, handle);
  if (open_host_ && c.host == open_host_) open_host_ = 0;
  if (!c.host && open_zone_ >= 0 && static_cast<int>(c.zone) == open_zone_) open_zone_ = -1;
}

bool App::shown_on_field(uint32_t handle) {
  const wx_card_info c = game_.card(viewer_, handle);
  if (c.host || c.zone >= game_.zones().size()) return false;  // 아래 카드는 장에서 안 보인다
  const std::string& n = game_.zones()[c.zone].name;
  // 에나는 빼 둔다: 많아지면 겹쳐서 고르기 어려워 늘 선택 창에 늘어놓는다(사용자 결정 2026-12-16)
  return n == "hand" || n == "life_cloth" || n == "check" || n == "key" || n.rfind("signi", 0) == 0 || n == "cheer" ||
         n == "lrig_center" || n.rfind("lrig_assist", 0) == 0;
}

void App::draw_field(ImVec2 pos, ImVec2 size) {
  ImGui::SetNextWindowPos(pos);
  ImGui::SetNextWindowSize(size);
  // 장 배경 그림(textures/bg)이 깔렸으면 바탕을 비운다(그림은 run()이 장·채팅 뒤에 깐다)
  ImGui::PushStyleColor(ImGuiCol_WindowBg, field_bg_ ? IM_COL32(0, 0, 0, 0) : IM_COL32(16, 19, 28, 255));
  // 배경 창: 눌러도 앞으로 올라오지 않는다(요청·더미 창이 뒤에 숨지 않게)
  ImGui::Begin(wxstr(1140), nullptr,
               ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize | ImGuiWindowFlags_NoCollapse |
                   ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoScrollWithMouse |
                   ImGuiWindowFlags_NoBringToFrontOnFocus);
  ImGui::PopStyleColor();
  const ImVec2 a = ImGui::GetWindowContentRegionMin(), b = ImGui::GetWindowContentRegionMax();
  const ImVec2 o(pos.x + a.x, pos.y + a.y);
  const float W = b.x - a.x, H = b.y - a.y;
  // 높이: 상대 패 + 양쪽 (시그니·루리그·라이프) + 내 패 + 가운데 줄. 폭: 내 쪽 -5.1 ~ 6.1(키), 상대 쪽은 거울이라 ±6.1
  const float side = 4 * kGap + 2 * kSlot + kLife;
  const float cw = std::min(W / 12.4f, (H - kBar) / (2 * side + kOppHand * kRatio + kRatio));
  const float top = (side + kOppHand * kRatio) * cw;
  const float cx = o.x + W / 2;
  const float cy = o.y + (H - (2 * side + kOppHand * kRatio + kRatio) * cw - kBar) / 2 + top + kBar / 2;

  field_center_ = ImVec2(cx, cy);
  field_min_ = pos;
  field_max_ = ImVec2(pos.x + size.x, pos.y + size.y);
  draw_side(1 - viewer_, ImVec2(cx, cy - kBar / 2), -1, cw);
  draw_side(viewer_, ImVec2(cx, cy + kBar / 2), 1, cw);
  draw_middle_bar(ImVec2(o.x, cy - kBar / 2), ImVec2(o.x + W, cy + kBar / 2));
  draw_speech();
  draw_exit_button(ImVec2(pos.x + size.x - 8, pos.y + 8));
  ImGui::End();
  draw_zone_window();
  draw_host_window();
  draw_action_menu();
  draw_ability_picker();
}

void App::end_battle() {
  if (host_ && host_->is_open()) {
    host_->back_to_room();
    screen_ = Screen::Host;
  } else if (guest_ && (guest_->connected() || guest_->connecting())) {
    if (game_.running()) game_.reset();  // 방장이 아직 방으로 안 돌아갔어도 나는 방 화면으로(접속은 그대로)
    screen_ = via_server_ ? Screen::Server : Screen::Join;
  } else if (game_.running()) {
    const bool replay = game_.replaying();
    game_.reset();
    screen_ = replay ? Screen::Replay : Screen::Solo;
    if (replay) reload_replay_list();
  }
  open_zone_ = -1;
  open_host_ = 0;
}

// 화면과 상관없이 매 프레임 부른다(게스트는 방장이 먼저 방으로 돌아가 대전이 닫혀도 창이 남는다)
void App::draw_end_dialog() {
  const bool over = game_.running() && game_.ended() && !game_.replaying();
  if (end_state_ == 0) {
    if (!over) return;
    end_state_ = 1;
    end_at_ = ImGui::GetTime() + 2.0;
    end_error_.clear();
    return;
  }
  if (end_state_ == 1) {
    if (ImGui::GetTime() < end_at_) return;
    end_state_ = 2;
    std::snprintf(end_name_, sizeof end_name_, "%s", game_.default_replay_name().c_str());
    ImGui::OpenPopup("##end");
  }
  const ImVec2 size = ImGui::GetIO().DisplaySize;
  ImGui::SetNextWindowPos(ImVec2(size.x / 2, size.y / 2), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  if (!ImGui::BeginPopupModal("##end", nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoTitleBar)) {
    end_state_ = 0;  // 다른 창에 밀려 닫혔다
    return;
  }
  ImGui::TextUnformatted(wxstr(1626));
  const int w = game_.winner();
  if (w == 0 || w == 1) {
    const std::string name = game_.record().side[w].name.empty() ? "P" + std::to_string(w + 1) : game_.record().side[w].name;
    ImGui::TextColored(ImVec4(1, 0.84f, 0.24f, 1), wxstr(1630), name.c_str());
    const int why = game_.win_reason();
    if (why == WX_WIN_SURRENDER || why == WX_WIN_TIMEOUT || why == WX_WIN_DISCONNECT) {
      ImGui::SameLine();
      ImGui::TextDisabled("(%s)", wxstr(why == WX_WIN_SURRENDER ? 1631 : why == WX_WIN_TIMEOUT ? 1633 : 1634));
    }
  }
  ImGui::Separator();
  const bool can_save = game_.has_record();
  ImGui::BeginDisabled(!can_save);
  ImGui::SetNextItemWidth(px(360));
  ImGui::InputText(portrait() ? "##replay_name" : wxstr(1627), end_name_, sizeof end_name_);
  bool close = false;
  if (ImGui::Button(wxstr(1628), ImVec2(px(170), 0))) {
    std::string path;
    if (game_.save_record(end_name_, path, end_error_)) close = true;
    else end_error_ = wxstr(1261) + end_error_;
  }
  ImGui::EndDisabled();
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1629), ImVec2(px(170), 0))) close = true;
  if (!end_error_.empty()) ImGui::TextColored(ImVec4(1, 0.4f, 0.4f, 1), "%s", end_error_.c_str());
  if (close) {
    ImGui::CloseCurrentPopup();
    end_state_ = 0;
    end_battle();
  }
  ImGui::EndPopup();
}

// 대전을 끝내는 버튼은 장 오른쪽 위 끝에 따로 둔다(가운데 줄의 턴 종료와 헷갈리지 않게). right_top = 버튼의 오른쪽 위
int App::my_seat() const {
  if (!game_.running() || game_.ended() || game_.replaying()) return -1;
  if (game_.remote()) return game_.seat() < 2 ? game_.seat() : -1;
  if (host_ && host_->is_open()) return host_->host_seat();
  if (ai_spectating()) return -1;
  if (ai_opponent_) return 1 - kAiSeat;
  return viewer_;  // 핫시트: 지금 보는 쪽
}

void App::surrender_now() {
  const int seat = my_seat();
  if (seat < 0) return;
  if (game_.remote()) {
    if (guest_) guest_->surrender();
    return;
  }
  if (ai_active()) ai_stop();
  game_.surrender(seat, WX_WIN_SURRENDER);
}

void App::draw_exit_button(ImVec2 right_top) {
  // 온라인: 방장은 방으로 돌아가고, 게스트는 나간다
  const bool hosting = host_ && host_->is_open();
  const char* label = hosting ? wxstr(1172) : game_.remote() ? wxstr(1171) : game_.replaying() ? wxstr(1170) : wxstr(1169);
  const float pad = ImGui::GetStyle().FramePadding.x * 2;
  const float exit_x = right_top.x - ImGui::CalcTextSize(label).x - pad;
  // 항복: 대전 중인 내 자리가 있을 때만. 묻고 나서
  const bool can_surrender = my_seat() >= 0;
  if (can_surrender) {
    ImGui::SetCursorScreenPos(ImVec2(exit_x - ImGui::CalcTextSize(wxstr(1631)).x - pad - 8, right_top.y));
    if (portrait() ? ImGui::Button(wxstr(1631)) : ImGui::SmallButton(wxstr(1631))) ImGui::OpenPopup("##surrender");
  }
  ImGui::SetCursorScreenPos(ImVec2(exit_x, right_top.y));
  const bool exit = portrait() ? ImGui::Button(label) : ImGui::SmallButton(label);
  // 온라인 대전 중에 나가기·방으로는 항복으로(docs/server-design.md 6)
  if (exit && can_surrender && online()) ImGui::OpenPopup("##surrender");
  if (ImGui::BeginPopupModal("##surrender", nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoTitleBar)) {
    ImGui::TextUnformatted(wxstr(1632));
    if (ImGui::Button(wxstr(1631), ImVec2(px(120), 0))) {
      surrender_now();
      ImGui::CloseCurrentPopup();
    }
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1077), ImVec2(px(120), 0))) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  }
  if (!exit || (can_surrender && online())) return;
  if (hosting) {
    host_->back_to_room();
    screen_ = Screen::Host;
  } else if (game_.remote()) {
    leave_online();
    screen_ = Screen::Menu;
  } else {
    const bool replay = game_.replaying();
    game_.reset();  // 혼자 하기 설정 화면으로(리플레이면 목록으로)
    screen_ = replay ? Screen::Replay : Screen::Solo;
    if (replay) reload_replay_list();
    open_zone_ = -1;
    open_host_ = 0;
  }
}

void App::draw_middle_bar(ImVec2 a, ImVec2 b) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  dl->AddRectFilled(a, b, IM_COL32(34, 40, 60, 255));
  const wx_game_info& g = game_.model(viewer_).game();
  char buf[128];
  std::snprintf(buf, sizeof buf, wxstr(1168), g.turn_count, g.turn_player + 1);
  const float fs = ImGui::GetFontSize();
  dl->AddText(ImVec2(a.x + 12, (a.y + b.y - fs) / 2),
              g.turn_player == viewer_ ? IM_COL32(120, 200, 255, 255) : IM_COL32(255, 140, 120, 255), buf);
  // 페이즈 줄: 지금 페이즈를 밝게
  static const std::pair<uint32_t, const char*> kPhases[] = {
      {WX_PHASE_UP, wxstr(1167)},     {WX_PHASE_DRAW, wxstr(1166)},   {WX_PHASE_ENA, wxstr(1152)}, {WX_PHASE_GROW, wxstr(1128)},
      {WX_PHASE_MAIN, wxstr(1034)}, {WX_PHASE_ATTACK, wxstr(1033)}, {WX_PHASE_END, wxstr(1165)}};
  float px = a.x + 12 + ImGui::CalcTextSize(buf).x + 20;
  const ClockState* clock = host_ && host_->is_open() ? &host_->clock() : guest_ ? &guest_->clock() : nullptr;
  const bool tall = portrait();
  const bool compact = tall || b.x - a.x < 1000;  // 좁으면 지금 페이즈만
  for (const auto& [bit, name] : kPhases) {
    const bool now = g.phase == bit;
    if (compact && !now) continue;
    const ImVec2 p0(px, a.y + 6), p1(px + ImGui::CalcTextSize(name).x + 16, b.y - 6);
    if (now) dl->AddRectFilled(p0, p1, IM_COL32(60, 120, 220, 255), 4.0f);
    dl->AddText(ImVec2(px + 8, (a.y + b.y - fs) / 2), now ? kText : kFaint, name);
    px = p1.x + 4;
  }
  if (game_.ended()) {
    std::snprintf(buf, sizeof buf, wxstr(1164), game_.winner() + 1);
    text_center(dl, fs * 1.2f, ImVec2((a.x + b.x) / 2, (a.y + b.y) / 2), IM_COL32(255, 215, 60, 255), buf);
  } else if (const ClockState* c = clock; c && c->on) {
    // 시간 제한: 가운데에 「P1 2:41  P2 3:00」. 고르는 사람은 밝게, 30초 아래는 빨갛게
    for (int p = 0; p < 2; ++p) {
      const int s = (std::max(0, c->left_ms[p]) + 999) / 1000;
      std::snprintf(buf, sizeof buf, "P%d %d:%02d", p + 1, s / 60, s % 60);
      const ImU32 col = s <= 30 && c->player == p ? IM_COL32(255, 90, 90, 255) : c->player == p ? kText : kFaint;
      text_center(dl, fs * 1.1f, ImVec2((a.x + b.x) / 2 + (p ? this->px(70.0f) : -this->px(70.0f)), (a.y + b.y) / 2), col, buf);
    }
  }
  // 오른쪽 버튼
  const float bh = b.y - a.y - 8;
  float x = b.x - 8;
  auto button = [&](const char* label) {
    const float w = ImGui::CalcTextSize(label).x + 24;
    x -= w;
    ImGui::SetCursorScreenPos(ImVec2(x, a.y + 4));
    x -= 6;
    return ImGui::Button(label, ImVec2(w, bh));
  };
  if (tall && button("  ≡  ")) open_sheet();  // 로그·설정·항복
  if (game_.practice() && !game_.replaying() && button(wxstr(1163))) {
    if (ai_active()) ai_undo();
    else game_.undo();
    picks_.clear();
  }
  if (tall) return;  // 지금 할 일은 패 위의 줄에(portrait.cpp)
  // 페이즈 줄과 오른쪽 버튼 사이: 지금 할 일
  draw_bar_request(ImVec2(px + 16, a.y), ImVec2(x - 16, b.y));
}

// 가운데 줄의 요청 칸: 안내, 확정·지우기·취소, 카드 없는 행동(페이즈 끝내기·리무브)
void App::draw_bar_request(ImVec2 a, ImVec2 b) {
  const auto& req = game_.request();
  if (!req || b.x <= a.x) return;
  const Request r = *req;  // 응답하면 요청이 바뀌므로 복사해 둔다
  const bool tall = portrait();
  const float line2 = a.y + ImGui::GetFontSize() * 1.35f;  // 세로 화면은 두 줄: 안내, 그 아래 버튼
  const float bh = tall ? b.y - line2 - 6 : b.y - a.y - 8;
  bool first = true;
  ImGui::SetCursorScreenPos(ImVec2(a.x, a.y + 4));
  ImGui::PushClipRect(a, b, true);
  if (!tall) ImGui::AlignTextToFramePadding();
  if (!mine(r)) {
    ImGui::TextColored(ImVec4(1.0f, 0.6f, 0.5f, 1), wxstr(1162), r.player + 1, hint_name(r.hint));
    ImGui::PopClipRect();
    return;
  }
  auto button = [&](const char* label, bool enabled = true) {
    if (tall && first) ImGui::SetCursorScreenPos(ImVec2(a.x, line2));
    else ImGui::SameLine();
    first = false;
    ImGui::BeginDisabled(!enabled);
    const bool pressed =
        ImGui::Button(label, ImVec2(tall ? std::max(px(100), ImGui::CalcTextSize(label, nullptr, true).x + px(24)) : 0, bh));
    ImGui::EndDisabled();
    return pressed;
  };
  if (place_handle_) {
    ImGui::TextColored(ImVec4(1.0f, 0.85f, 0.25f, 1), wxstr(1161),
                       game_.card_label(viewer_, place_handle_).c_str());
    if (button(wxstr(1160))) place_handle_ = 0;
    ImGui::PopClipRect();
    return;
  }
  ImGui::TextColored(ImVec4(0.55f, 0.8f, 1.0f, 1), "%s", hint_name(r.hint));
  if (r.source) {
    ImGui::SameLine();
    source_label(r.source);
  }
  if (r.type == WX_REQ_SELECT_ACTION) {
    const wx_game_info& g = game_.model(viewer_).game();
    for (const auto& o : r.options) {
      if (o.handle) continue;
      // 프리어택·디펜스 스텝의 끝내기는 어택 페이즈를 끝내는 것이 아니라 어택 스텝으로 넘어간다
      std::string label = o.kind != WX_ACT_END ? action_label(o)
                          : (r.hint == WX_HINT_PRE_ATTACK || r.hint == WX_HINT_DEFENSE) ? std::string(wxstr(1159))
                                                                                       : std::string(phase_name(g.phase)) + wxstr(1158);
      label += "##a" + std::to_string(o.value);
      if (button(label.c_str())) {
        picks_.clear();
        game_.respond({o.value});
        ImGui::PopClipRect();
        return;
      }
    }
  } else if (r.type == WX_REQ_SELECT_CARDS) {
    ImGui::SameLine();
    if (r.min == r.max)
      ImGui::Text("%zu/%u", picks_.size(), r.max);
    else
      ImGui::Text("%zu (%u~%u)", picks_.size(), r.min, r.max);
    if (button(picks_.empty() && r.min == 0 ? wxstr(1157) : wxstr(1156), picks_ok())) confirm_picks();
    if (!picks_.empty() && button(wxstr(1080))) picks_.clear();
  }
  if (r.cancelable && button(wxstr(1077))) {
    picks_.clear();
    game_.cancel();
  }
  if (prompt_needed_ && button(prompt_collapsed_ ? wxstr(1155) : tall ? wxstr(1478) : wxstr(1154))) prompt_collapsed_ = !prompt_collapsed_;
  const std::string& retry = game_.retry(viewer_);
  if (!retry.empty()) {
    ImGui::SameLine();
    ImGui::TextColored(ImVec4(1, 0.5f, 0.4f, 1), wxstr(1153), retry.c_str());
  }
  ImGui::PopClipRect();
}

// mid: 가운데 줄의 이쪽 가장자리, s: 아래로 펼치면 1(나), 위로 펼치면 -1(상대)
void App::draw_side(int p, ImVec2 mid, float s, float cw) {
  ImGui::PushID(p);
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const float S = kSlot * cw, g = kGap * cw, L = kLife * cw;
  auto at = [&](float x, float y) { return ImVec2(mid.x + s * x * cw, mid.y + s * y); };
  const float y_signi = g + S / 2, y_lrig = g + S + g + S / 2, y_life = g + S + g + S + g + L / 2;
  const float hand_w = p == viewer_ ? cw : kOppHand * cw;
  const float y_hand = g + S + g + S + g + L + g + hand_w * kRatio / 2;
  auto cards_of = [&](const char* n) { return game_.zone_cards(viewer_, game_.zone(static_cast<uint8_t>(p), n)); };

  // 에나: 왼쪽 끝 세로 줄(시그니·루리그 줄 높이). 가로 카드를 겹친다
  CardOpt eo;
  eo.rot = true;
  eo.dir = ImVec2(0, s);
  eo.from_start = true;  // 가운데 줄 쪽부터 쌓는다
  const auto ena = cards_of("ena");
  const float ena_span = g + 2 * S;
  const ImVec2 ena_c = at(-4.5f, g + ena_span / 2);
  slot_rect(dl, ena_c, ImVec2(0.8f * cw * kRatio + 6, ena_span), kSlotFill);
  if (ena.empty()) text_center(dl, ImGui::GetFontSize() * 0.8f, ena_c, kFaint, wxstr(1152));
  note_zone(game_.zone(static_cast<uint8_t>(p), "ena"), ena_c, 0.8f * cw, true);
  card_row(ena, ena_c, ena_span - 6, 0.8f * cw, eo);
  if (!ena.empty())
    badge(dl, ImGui::GetFontSize() * 0.8f, at(-4.5f, g + ImGui::GetFontSize() * 0.6f), IM_COL32(0, 0, 0, 200),
          wxstr(1151) + std::to_string(ena.size()));

  // 시그니 줄. 치어 존은 그 플레이어가 처음 쓴 뒤부터(용어집: チアゾーン)
  if (game_.model(viewer_).used(p, FieldModel::kUsedCheer)) field_slot(p, "cheer", at(-3.0f, y_signi), cw);
  field_slot(p, "signi_left", at(-1.5f, y_signi), cw);
  field_slot(p, "signi_center", at(0, y_signi), cw);
  field_slot(p, "signi_right", at(1.5f, y_signi), cw);
  pile(p, "main_deck", at(3.0f, y_signi), cw, false);
  pile(p, "trash", at(4.2f, y_signi), cw, false);

  // 루리그 줄. 체크 존은 루리그 왼쪽(실제 매트처럼), 키는 오른쪽 끝
  pile(p, "check", at(-3.0f, y_lrig), cw, false);
  field_slot(p, "lrig_assist_left", at(-1.5f, y_lrig), cw);
  field_slot(p, "lrig_center", at(0, y_lrig), cw);
  field_slot(p, "lrig_assist_right", at(1.5f, y_lrig), cw);
  pile(p, "lrig_deck", at(3.0f, y_lrig), cw, true);
  pile(p, "lrig_trash", at(4.2f, y_lrig), cw, false);
  field_slot(p, "key", at(5.4f, y_lrig), cw);

  // 라이프 클로스: 가로 카드를 옆으로 겹친다
  const auto life = cards_of("life_cloth");
  CardOpt lo;
  lo.rot = true;
  lo.dir = ImVec2(s, 0);
  note_zone(game_.zone(static_cast<uint8_t>(p), "life_cloth"), at(0, y_life), L * 0.92f, true);
  card_row(life, at(0, y_life), 4.4f * cw, L * 0.92f, lo);
  zone_button(p, "exclude", at(3.6f, y_life));
  // 【ビート】는 그 플레이어가 처음 쓴 뒤부터 보인다
  if (game_.model(viewer_).used(p, FieldModel::kUsedBeat)) zone_button(p, "beat", at(4.8f, y_life));
  // 루리그 존의 뒷면 카드(WXDi-P09-066)는 그 플레이어가 처음 쓴 뒤부터. 주인만 앞면을 본다
  if (game_.model(viewer_).used(p, FieldModel::kUsedLrigFaceDown)) zone_button(p, "lrig_facedown", at(5.4f, y_lrig + S * 0.62f));

  // 패
  CardOpt ho;
  ho.dir = ImVec2(s, 0);
  note_zone(game_.zone(static_cast<uint8_t>(p), "hand"), at(0, y_hand), hand_w, false);
  card_row(cards_of("hand"), at(0, y_hand), 6.4f * cw, hand_w, ho);

  // 장 바깥 가장자리: 창 끝까지(넓은 창에서 남는 자리를 쓴다), 너무 넓으면 -9.3칸까지
  const float edge = at(-9.3f, 0).x, win = s > 0 ? field_min_.x + 6 : field_max_.x - 6;
  const float outer = s > 0 ? std::max(edge, std::min(win, at(-6.15f, 0).x)) : std::min(edge, std::max(win, at(-6.15f, 0).x));
  // 플레이어 정보: 에나 줄 바깥(장 가장자리)의 시그니·루리그 줄 높이(상대는 거울로 오른쪽 위)
  const ImVec2 a(outer, at(0, g).y), b = at(-5.12f, y_life - L / 2 - g / 2);
  player_panel(p, ImVec2(std::min(a.x, b.x), std::min(a.y, b.y)), ImVec2(std::max(a.x, b.x), std::max(a.y, b.y)),
               static_cast<int>(life.size()));
  // SD 캐릭터 칸(내 쪽만): 라이프·패 줄의 바깥 끝 영역 안에 정사각형(SD 그림은 1:1). 벽에서 조금 띄우고 위아래는 가운데.
  // 그리기는 draw_speech가 장 맨 위에
  if (p == viewer_) {
    const ImVec2 c0(outer, at(0, y_life - L / 2).y), c1 = at(-3.4f, y_hand + hand_w * kRatio / 2);
    const ImVec2 r0(std::min(c0.x, c1.x), std::min(c0.y, c1.y)), r1(std::max(c0.x, c1.x), std::max(c0.y, c1.y));
    const float margin = std::max(ImGui::GetFontSize(), (r1.x - r0.x) * 0.1f);
    const float side = std::max(0.0f, std::min(r1.x - r0.x - margin, r1.y - r0.y));
    const float x0 = c0.x < c1.x ? r0.x + margin : r1.x - margin - side, y0 = (r0.y + r1.y - side) / 2;
    sd_lo_ = ImVec2(x0, y0);
    sd_hi_ = ImVec2(x0 + side, y0 + side);
    sd_align_ = 0.5f;
  }
  ImGui::PopID();
}

// SD 캐릭터와 말풍선(내 쪽만): 양쪽의 알림을 한 말풍선에 쌓는다(예전 알림 창처럼 「나·상대 · 카드」 머리 + 내용).
// 알림마다 3초쯤 뒤 흐려지며 빠지고, 다 빠지면 말풍선도 사라진다
void App::draw_speech() {
  if (sd_.empty() || sd_hi_.x <= sd_lo_.x) return;
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const double now = ImGui::GetTime();
  const float fs = ImGui::GetFontSize();
  const auto [lo, hi] = draw_sd(dl, sd_, sd_lo_, sd_hi_, sd_align_);
  constexpr float kFadeIn = 0.15f, kHold = 2.6f, kEnd = 3.0f;
  std::erase_if(speech_, [&](const Toast& t) { return now - t.t0 > kEnd; });
  if (speech_.empty() || hi.x <= lo.x) return;
  auto fade = [&](const Toast& t) {
    const float e = static_cast<float>(now - t.t0);
    return e < kFadeIn ? e / kFadeIn : e > kHold ? 1.0f - (e - kHold) / (kEnd - kHold) : 1.0f;
  };
  // 말풍선: 캐릭터 머리 높이에서 장 쪽(화면 가운데 쪽)으로
  const bool right = (lo.x + hi.x) / 2 < field_center_.x;
  const float wrap = std::max(fs * 8, std::min(fs * 22, std::abs(field_center_.x - (right ? hi.x : lo.x)) - fs));
  const float pad = fs * 0.5f, gap = fs * 0.6f;
  struct Part {
    std::string head;
    ImVec2 hs, bs;
  };
  std::vector<Part> parts;
  float bw = 0, bh = pad;
  for (const Toast& t : speech_) {
    Part pt;
    if (!t.said) {
      pt.head = std::string(t.who == viewer_ ? wxstr(1120) : wxstr(1119)) + " · " +
                (t.cid ? game_.db().text_of(t.cid).name : std::string(wxstr(1118)));
      pt.hs = rich_text_at(dl, ImVec2(0, 0), pt.head, wrap, 0, false);
    }
    pt.bs = rich_text_at(dl, ImVec2(0, 0), t.body, wrap, 0, false);
    bw = std::max({bw, pt.hs.x, pt.bs.x});
    bh += pt.hs.y + 2 + pt.bs.y + pad;
    parts.push_back(std::move(pt));
  }
  bw += 2 * pad;
  float alpha = 0;
  for (const Toast& t : speech_) alpha = std::max(alpha, fade(t));
  const float top = std::clamp(lo.y, field_min_.y + 4, std::max(field_min_.y + 4, field_max_.y - bh - 4));
  const ImVec2 a(right ? hi.x + gap : lo.x - gap - bw, top), b(a.x + bw, a.y + bh);
  const ImU32 fill = IM_COL32(12, 14, 22, static_cast<int>(225 * alpha)), edge = IM_COL32(200, 205, 220, static_cast<int>(230 * alpha));
  dl->AddRectFilled(a, b, fill, fs * 0.6f);
  dl->AddRect(a, b, edge, fs * 0.6f, 0, 2.0f);
  // 꼬리: 캐릭터 쪽
  const float ty = a.y + std::min(bh * 0.5f, fs * 1.4f), tx = right ? a.x : b.x, d = right ? -gap : gap;
  dl->AddTriangleFilled(ImVec2(tx, ty - fs * 0.35f), ImVec2(tx + d, ty + fs * 0.1f), ImVec2(tx, ty + fs * 0.35f), fill);
  dl->AddLine(ImVec2(tx, ty - fs * 0.35f), ImVec2(tx + d, ty + fs * 0.1f), edge, 2.0f);
  dl->AddLine(ImVec2(tx + d, ty + fs * 0.1f), ImVec2(tx, ty + fs * 0.35f), edge, 2.0f);
  float y = a.y + pad;
  for (size_t i = 0; i < speech_.size(); ++i) {
    const Toast& t = speech_[i];
    const float al = fade(t);
    const ImVec4 hc = t.who == viewer_ ? ImVec4(0.45f, 0.75f, 1.0f, al) : ImVec4(1.0f, 0.55f, 0.45f, al);
    if (i > 0) dl->AddLine(ImVec2(a.x + pad, y - pad / 2), ImVec2(b.x - pad, y - pad / 2), IM_COL32(90, 95, 110, static_cast<int>(200 * al)));
    if (!t.said) rich_text_at(dl, ImVec2(a.x + pad, y), parts[i].head, wrap, ImGui::GetColorU32(hc));
    rich_text_at(dl, ImVec2(a.x + pad, y + parts[i].hs.y + 2), t.body, wrap, ImGui::GetColorU32(t.said ? hc : ImVec4(1, 1, 1, al)));
    y += parts[i].hs.y + 2 + parts[i].bs.y + pad;
  }
}

std::string App::player_name(int p) const {
  if (host_) return host_->room().seat[p & 1].name;
  if (guest_) return guest_->room().seat[p & 1].name;
  // 리플레이: 기록된 이름(온라인 이름·닉네임·「AI」)
  if (game_.replaying()) return game_.replay().side[p & 1].name;
  // AI전: 기록에 넣은 이름(AI 자리는 「AI」)
  if (ai_opponent_) return game_.record().side[p & 1].name;
  if (p == viewer_ && nick_[0]) return nick_;  // 혼자 하기: 내 자리는 설정의 닉네임
  return "P" + std::to_string(p + 1);
}

std::string App::player_avatar(int p) const {
  if (host_) return host_->room().seat[p & 1].avatar;
  if (guest_) return guest_->room().seat[p & 1].avatar;
  return p == viewer_ ? avatar_ : std::string();  // 혼자 하기: 내 자리만(AI는 없음)
}

// 플레이어 정보 칸: 이름, 코인(아이콘 5칸), 라이프·패 상한, 처음 쓴 뒤부터 보이는 수치(登録者数).
// 플레이어에 걸리는 효과(ルリグバリア 등)가 생기면 여기에 줄을 더한다
void App::player_panel(int p, ImVec2 lo, ImVec2 hi, int life) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  dl->AddRectFilled(lo, hi, IM_COL32(22, 26, 36, 200), 6.0f);
  dl->AddRect(lo, hi, IM_COL32(60, 68, 90, 255), 6.0f);
  const FieldModel& m = game_.model(viewer_);
  const wx_player_info& info = m.player(p);
  const float fs = ImGui::GetFontSize(), pad = fs * 0.5f;
  const bool strip = hi.y - lo.y < fs * 3.2f;  // 낮은 칸(세로 화면): 프사·이름·코인·수치·배지를 한 줄에
  // 프사(있을 때): 칸이 넓으면 신분증처럼 왼쪽에 정사각형, 정보는 오른쪽(정보 칸은 글자 8자 남짓).
  // 좁으면(창이 좁아 장 바깥 자리가 없다) 위에 정사각형, 정보는 그 아래
  const std::string avatar = player_avatar(p);
  const float info_w = fs * 8;
  float av = 0;
  bool side = false;
  if (!avatar.empty()) {
    av = std::min(hi.y - lo.y - pad, hi.x - lo.x - pad * 1.5f - info_w);
    side = av >= fs * 3;
    if (strip) av = hi.y - lo.y - pad, side = true;
    if (!side) av = std::max(0.0f, std::min(hi.x - lo.x - pad, (hi.y - lo.y) * 0.5f));
  }
  if (av > 0) draw_avatar(dl, avatar, ImVec2(lo.x + pad / 2, lo.y + pad / 2), ImVec2(lo.x + pad / 2 + av, lo.y + pad / 2 + av));
  float x0 = side ? lo.x + av + pad * 1.5f : lo.x + pad;  // 정보 칸 왼쪽
  const float w = hi.x - x0 + pad;                              // 정보 칸 너비(양쪽 여백 포함)
  float y = lo.y + (av > 0 && !side ? av + pad : pad);
  auto line = [&](float size, ImU32 col, const std::string& s) {
    const float room = strip ? std::max(1.0f, std::min(fs * 8, hi.x - pad - x0)) : w - 2 * pad;
    size = fit_size(size, s, room);
    if (strip) y = (lo.y + hi.y - size) / 2;
    dl->AddText(nullptr, size, ImVec2(x0, y), col, s.c_str());
    if (strip) x0 += ImGui::GetFont()->CalcTextSizeA(size, FLT_MAX, 0, s.c_str()).x + pad;
    else y += size * 1.35f;
  };
  std::string name = player_name(p);
  if (name.empty()) name = "P" + std::to_string(p + 1);
  line(fs, p == viewer_ ? IM_COL32(120, 200, 255, 255) : IM_COL32(255, 140, 120, 255), name);

  // 코인: 상한 5개 자리, 가진 만큼 밝게
  const float icon = std::min(fs * (strip ? 1.0f : 1.3f), (w - 2 * pad) / 5.4f);
  if (strip) y = (lo.y + hi.y - icon) / 2;
  std::string coin_path;
  for (const auto& seg : icons_.split("《コインアイコン》"))
    if (!seg.image.empty()) coin_path = seg.image;
  const Texture& coin = coin_path.empty() ? Texture{} : tex_.path(coin_path);
  for (int i = 0; i < 5; ++i) {
    const ImVec2 c0(x0 + i * icon * 1.08f, y), c1(c0.x + icon, c0.y + icon);
    const bool have = i < static_cast<int>(info.coins);
    if (coin.id)
      dl->AddImage(coin.id, c0, c1, ImVec2(0, 0), ImVec2(1, 1), have ? IM_COL32_WHITE : IM_COL32(255, 255, 255, 45));
    else
      dl->AddCircleFilled(ImVec2((c0.x + c1.x) / 2, (c0.y + c1.y) / 2), icon * 0.42f,
                          have ? IM_COL32(230, 190, 70, 255) : IM_COL32(80, 80, 90, 120));
  }
  if (strip) x0 += icon * 5.4f + pad;
  y += icon * 1.25f;

  line(fs * 0.85f, kFaint, wxstr(1150) + std::to_string(life) + wxstr(1149) + std::to_string(info.hand_limit));
  // 플레이어에 붙는 것(배리어·라이버·登録者数·絆): 가진 것만 작은 배지로, 수는 오른쪽 아래, 마우스를 올리면 설명.
  // 플레이어에 걸리는 효과가 늘면 여기에 배지를 더한다
  struct Badge {
    const char* glyph;
    ImU32 col;
    uint32_t count;
    std::string tip;
  };
  std::vector<Badge> badges;
  if (const uint32_t sb = m.barrier(p, 0)) badges.push_back({"シ", IM_COL32(70, 140, 210, 255), sb, wxstr(1146) + std::to_string(sb)});
  if (const uint32_t lb = m.barrier(p, 1)) badges.push_back({"ル", IM_COL32(120, 90, 200, 255), lb, wxstr(1582) + std::to_string(lb)});
  if (const uint32_t lv = m.barrier(p, 2)) badges.push_back({"コ", IM_COL32(210, 130, 60, 255), lv, wxstr(1573) + std::to_string(lv)});
  if (m.used(p, FieldModel::kUsedSubscribers))
    badges.push_back({"登", IM_COL32(170, 150, 70, 255), info.subscribers, wxstr(1148) + std::to_string(info.subscribers) + wxstr(1147)});
  if (const auto& bonds = m.bonds(p); !bonds.empty()) {
    std::string tip = "絆 " + std::to_string(bonds.size()) + wxstr(1143);
    for (const wx::Cid b : bonds) tip += "\n " + game_.db().text_of(b).name;
    badges.push_back({"絆", IM_COL32(200, 90, 140, 255), static_cast<uint32_t>(bonds.size()), tip});
  }
  if (!badges.empty()) {
    const float bs = std::min(fs * 1.5f, (w - 2 * pad) / 5.6f), gap = bs * 0.22f;
    float x = x0;
    if (strip) y = (lo.y + hi.y - bs) / 2;
    for (const Badge& bd : badges) {
      if (!strip && x + bs > hi.x - pad) {  // 줄이 차면 다음 줄
        x = x0;
        y += bs + gap;
      }
      const ImVec2 a(x, y), b(x + bs, y + bs);
      dl->AddRectFilled(a, b, bd.col, bs * 0.22f);
      dl->AddRect(a, b, IM_COL32(255, 255, 255, 70), bs * 0.22f);
      const float gs = bs * 0.62f;
      const ImVec2 gsz = ImGui::GetFont()->CalcTextSizeA(gs, FLT_MAX, 0, bd.glyph);
      dl->AddText(nullptr, gs, ImVec2(a.x + (bs - gsz.x) / 2 - bs * 0.06f, a.y + (bs - gsz.y) / 2 - bs * 0.06f), IM_COL32_WHITE, bd.glyph);
      icon_count(dl, b.x, b.y, bs * 0.5f, std::to_string(bd.count), true);
      if (ImGui::IsMouseHoveringRect(a, b) && ImGui::IsWindowHovered(ImGuiHoveredFlags_AllowWhenBlockedByActiveItem))
        ImGui::SetTooltip("%s", bd.tip.c_str());
      x += bs + gap;
    }
    if (strip) x0 = x + pad;
    y += bs + gap;
  }
  // 플레이어가 얻은 【起】(「このゲームの間、あなたは以下の能力を得る」): 쓸 수 있으면 칸을 밝히고 누르면 고르기 창
  if (p == viewer_ && !card_actions(kPlayerAbility).empty()) {
    dl->AddRect(lo, hi, IM_COL32(255, 210, 90, 255), 6.0f, 0, 2.5f);
    line(fs * 0.85f, IM_COL32(255, 210, 90, 255), wxstr(1142));
    const ImVec2 back = ImGui::GetCursorScreenPos();
    ImGui::SetCursorScreenPos(lo);
    ImGui::PushID(p);
    if (ImGui::InvisibleButton("##player_ability", ImVec2(hi.x - lo.x, hi.y - lo.y))) ability_handle_ = kPlayerAbility;
    ImGui::PopID();
    ImGui::SetCursorScreenPos(back);
  }
}

// 시그니·루리그·키 칸: 맨 위 카드 한 장
void App::field_slot(int p, const char* name, ImVec2 c, float cw, ImVec2 cell) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const int z = game_.zone(static_cast<uint8_t>(p), name);
  const bool gate = z >= 0 && game_.model(viewer_).gate(static_cast<uint16_t>(z));
  if (cell.x <= 0) cell = ImVec2(kSlot * cw, kSlot * cw);
  const float S = std::min(cell.x, cell.y), bx = cell.x / 2, by = cell.y / 2;
  slot_rect(dl, c, cell, gate ? kGateFill : kSlotFill);
  const auto cards = game_.zone_cards(viewer_, z);
  // 다운한 카드가 좁은 칸을 넘지 않게
  if (!cards.empty() && (game_.card(viewer_, cards.back()).flags & 1)) cw = std::min(cw, cell.x / kRatio);
  note_zone(z, c, cw, false);
  const float fs = ImGui::GetFontSize() * 0.8f;
  // 효과로 지워진 존: 칸에 X
  const auto& zones = game_.model(viewer_).zones();
  if (z >= 0 && static_cast<size_t>(z) < zones.size() && zones[z].absent) {
    const float h = S * 0.42f, th = std::max(3.0f, S * 0.05f);
    const ImU32 red = IM_COL32(220, 70, 70, 230);
    dl->AddLine(ImVec2(c.x - h, c.y - h), ImVec2(c.x + h, c.y + h), red, th);
    dl->AddLine(ImVec2(c.x - h, c.y + h), ImVec2(c.x + h, c.y - h), red, th);
    text_center(dl, fit_size(fs, wxstr(1141), S * 0.9f), ImVec2(c.x, c.y + h + fs * 0.6f), red, wxstr(1141));
    return;
  }
  if (cards.empty()) text_center(dl, fit_size(fs, zone_label(name), S * 0.9f), c, kFaint, zone_label(name));
  // 존 선택 요청: 칸 전체를 누른다. 겹치면 먼저 넣은 항목이 눌리므로 카드보다 먼저 넣는다
  // 존 고르기 요청이면 그 응답 값, 배치 중이면 이 존에 내는 행동 번호
  int choice = zone_choice(z);
  if (choice < 0 && place_handle_)
    for (const auto& o : card_actions(place_handle_))
      if (o.kind == WX_ACT_PLAY_SIGNI && o.zone == z) choice = static_cast<int>(o.value);
  bool chosen = false;
  if (choice >= 0) {
    ImGui::SetCursorScreenPos(ImVec2(c.x - bx, c.y - by));
    ImGui::PushID(name);
    chosen = ImGui::InvisibleButton("zone", cell);
    ImGui::PopID();
  }
  // 끌어다 놓기
  if (choice >= 0 && drag_handle_ && ImGui::IsMouseReleased(0) &&
      ImGui::IsMouseHoveringRect(ImVec2(c.x - bx, c.y - by), ImVec2(c.x + bx, c.y + by)))
    chosen = true;
  CardOpt opt;
  // 치어 존의 시그니도 장의 시그니(용어집: チアゾーン)
  opt.stats = std::string(name).rfind("signi", 0) == 0 || std::string(name).rfind("lrig_", 0) == 0 || std::string(name) == "cheer";
  // 【トラップ】: 칸 왼쪽 아래, 【シード】: 오른쪽 아래에 작게. 겹치면 이쪽이 눌리게 먼저 넣고, 시그니 위에 다시 그린다
  const uint32_t trap = z >= 0 ? game_.model(viewer_).trap(static_cast<uint16_t>(z)) : 0;
  const float tw = cw * 0.34f;
  const ImVec2 tc(c.x - bx + tw * 0.55f, c.y + by - tw * kRatio * 0.55f);
  const uint32_t seed = z >= 0 ? game_.model(viewer_).seed(static_cast<uint16_t>(z)) : 0;
  const ImVec2 sc(c.x + bx - tw * 0.55f, tc.y);
  // 【マジックボックス】: 가운데 아래
  const uint32_t box = z >= 0 ? game_.model(viewer_).magicbox(static_cast<uint16_t>(z)) : 0;
  const ImVec2 bxc(c.x, tc.y);
  if (trap) card_widget(trap, tc, tw, CardOpt{});
  if (seed) card_widget(seed, sc, tw, CardOpt{});
  if (box) card_widget(box, bxc, tw, CardOpt{});
  // 그 밖의 뒷면 층(효과로 뒷면이 된 카드·오리카 층): 칸 위쪽에 가로로
  const auto others = z >= 0 ? game_.model(viewer_).layers(static_cast<uint16_t>(z)) : std::vector<std::pair<uint32_t, uint32_t>>{};
  auto other_at = [&](size_t i) {
    return ImVec2(c.x + (static_cast<float>(i) - (others.size() - 1) / 2.0f) * tw * 1.1f, c.y - by + tw * kRatio * 0.55f);
  };
  for (size_t i = 0; i < others.size(); ++i) card_widget(others[i].second, other_at(i), tw, CardOpt{});
  if (!cards.empty()) card_widget(cards.back(), c, cw, opt);
  // 키를 여러 장 낼 수 있을 때(夢限 -Ｐ-): 맨 위 키만 그리고 장 수 배지를 누르면 모두 펼쳐 본다
  if (cards.size() > 1) {
    const std::string label = zone_label(name) + " " + std::to_string(cards.size()) + wxstr(1140);
    const ImVec2 bc(c.x, c.y + by - fs * 0.7f);
    badge(dl, fs, bc, IM_COL32(0, 0, 0, 200), label);
    const float bw = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, label.c_str()).x + fs;
    ImGui::SetCursorScreenPos(ImVec2(bc.x - bw / 2, bc.y - fs * 0.7f));
    ImGui::PushID(name);
    if (ImGui::InvisibleButton("stack", ImVec2(bw, fs * 1.4f))) {
      open_zone_ = z;
      zone_focus_ = true;
    }
    ImGui::PopID();
  }
  auto set_layer = [&](uint32_t h, ImVec2 p, ImU32 color) {
    if (!h) return;
    draw_card_face(game_.card(viewer_, h), p, tw, false, false);
    dl->AddRect(ImVec2(p.x - tw / 2, p.y - tw * kRatio / 2), ImVec2(p.x + tw / 2, p.y + tw * kRatio / 2),
                selectable(h) ? glow(kSelectGlow) : color, 2.0f, 0, 2.0f);
  };
  set_layer(trap, tc, IM_COL32(230, 180, 60, 255));
  set_layer(seed, sc, IM_COL32(90, 210, 110, 255));
  set_layer(box, bxc, IM_COL32(200, 90, 200, 255));
  for (size_t i = 0; i < others.size(); ++i) set_layer(others[i].second, other_at(i), IM_COL32(120, 170, 230, 255));
  if (gate) badge(dl, fs, ImVec2(c.x, c.y - by + fs * 0.6f), IM_COL32(120, 60, 170, 230), "ゲート");
  // 【ウィルス】: 칸 위쪽 배지(【ゲート】가 있으면 그 아래). 아래쪽은 파워 표시 자리라 피한다
  if (z >= 0 && game_.model(viewer_).virus(static_cast<uint16_t>(z)))
    badge(dl, fs, ImVec2(c.x, c.y - by + fs * (gate ? 2.0f : 0.6f)), IM_COL32(40, 140, 60, 230), "ウィルス");
  // 【ハスターリク】: 아래쪽은 파워 자리라 위쪽 배지 줄에 이어서
  if (z >= 0 && game_.model(viewer_).hastur(static_cast<uint16_t>(z))) {
    const bool virus = game_.model(viewer_).virus(static_cast<uint16_t>(z));
    badge(dl, fs, ImVec2(c.x, c.y - by + fs * (0.6f + 1.4f * ((gate ? 1 : 0) + (virus ? 1 : 0)))), IM_COL32(150, 40, 60, 230), "ハスターリク");
  }
  // 지정된 존(「シグニゾーン１つを指定する」, 3.46): 위쪽 배지 줄 끝에 배지, 칸에 손을 올리면 걸린 효과와 그 카드
  if (z >= 0 && !game_.model(viewer_).zone_effects(static_cast<uint16_t>(z)).empty()) {
    const auto& m = game_.model(viewer_);
    const int row = (gate ? 1 : 0) + (m.virus(static_cast<uint16_t>(z)) ? 1 : 0) + (m.hastur(static_cast<uint16_t>(z)) ? 1 : 0);
    badge(dl, fs, ImVec2(c.x, c.y - by + fs * (0.6f + 1.4f * row)), IM_COL32(40, 110, 170, 230), wxstr(1691));
    if (ImGui::IsMouseHoveringRect(ImVec2(c.x - bx, c.y - by), ImVec2(c.x + bx, c.y + by)) &&
        ImGui::IsWindowHovered(ImGuiHoveredFlags_AllowWhenBlockedByActiveItem)) {
      ImGui::BeginTooltip();
      ImGui::PushTextWrapPos(ImGui::GetFontSize() * 22);
      ImGui::TextColored(ImVec4(0.45f, 0.75f, 1.0f, 1), "%s", wxstr(1690));
      zone_effect_lines(static_cast<uint16_t>(z), ImGui::GetFontSize() * 22);
      ImGui::PopTextWrapPos();
      ImGui::EndTooltip();
    }
  }
  if (choice >= 0)
    dl->AddRect(ImVec2(c.x - bx, c.y - by), ImVec2(c.x + bx, c.y + by), glow(kZoneGlow), 6.0f, 0, 3.0f);
  if (chosen) {
    place_handle_ = 0;
    game_.respond({static_cast<uint32_t>(choice)});
  }
}

// 덱·트래시 같은 더미: 맨 위 카드와 장 수. 누르면 펼쳐 본다(비공개 더미 제외)
void App::pile(int p, const char* name, ImVec2 c, float cw, bool lrig_back) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const int z = game_.zone(static_cast<uint8_t>(p), name);
  const auto cards = game_.zone_cards(viewer_, z);
  const float h = cw * kRatio;
  note_zone(z, c, cw, false);
  slot_rect(dl, c, ImVec2(cw, h), kSlotFill);
  const float fs = ImGui::GetFontSize() * 0.8f;
  wx_card_info top{};
  // 맨 위 카드. 날아오는 중인 카드는 도착할 때까지 그 아래 카드를 보인다
  auto top_it = cards.rbegin();
  while (top_it != cards.rend() && in_flight(*top_it)) ++top_it;
  if (top_it != cards.rend()) {
    top = game_.card(viewer_, *top_it);
    if (lrig_back) top.known = 0;  // 루리그 덱은 주인이 알아도 더미는 뒷면으로(펼치면 보인다)
    draw_card_face(top, c, cw, false, lrig_back);
  } else {
    text_center(dl, fit_size(fs, zone_label(name), cw * 0.9f), c, kFaint, zone_label(name));
  }
  const bool can = std::any_of(cards.begin(), cards.end(), [&](uint32_t hd) { return selectable(hd); });
  const bool act = std::any_of(cards.begin(), cards.end(), [&](uint32_t hd) { return !card_actions(hd).empty(); });
  if (can || act)
    dl->AddRect(ImVec2(c.x - cw / 2, c.y - h / 2), ImVec2(c.x + cw / 2, c.y + h / 2), glow(can ? kSelectGlow : kActGlow), 6.0f,
                0, 3.0f);
  if (!cards.empty()) {
    // 이름까지 넣으면 카드보다 넓을 때는 장 수만
    std::string label = zone_label(name) + " " + std::to_string(cards.size());
    if (ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, label.c_str()).x > cw * 0.85f) label = std::to_string(cards.size());
    badge(dl, fs, ImVec2(c.x, c.y + h / 2 - fs * 0.7f), IM_COL32(0, 0, 0, 190), label);
  }
  ImGui::SetCursorScreenPos(ImVec2(c.x - cw / 2, c.y - h / 2));
  ImGui::PushID(name);
  // 아는 카드가 하나라도 있으면 펼쳐 볼 수 있다(덱·라이프는 모두 뒷면이라 안 열린다)
  const bool any_known = std::any_of(cards.begin(), cards.end(), [&](uint32_t hd) { return game_.card(viewer_, hd).known; });
  if (ImGui::InvisibleButton("pile", ImVec2(cw, h)) && (any_known || can || act)) {
    open_zone_ = z;
    zone_focus_ = true;
  }
  if (item_hovered() && top.known) {
    hover_frame_ = ImGui::GetFrameCount();
    preview_cid_ = preview_idx_cid_ = top.cid;
    preview_idx_ = top.print;
    preview_handle_ = top.handle;
  }
  ImGui::PopID();
}

// 카드 여러 장을 opt.dir 방향으로 늘어놓는다. span을 넘으면 겹친다
void App::card_row(const std::vector<uint32_t>& cards, ImVec2 c, float span, float w, const CardOpt& opt) {
  if (cards.empty()) return;
  const bool across = opt.dir.x != 0;  // 가로로 늘어놓는가
  const ImVec2 box = opt.rot ? ImVec2(w * kRatio, w) : ImVec2(w, w * kRatio);  // 화면에서 차지하는 크기
  const float len = across ? box.x : box.y;
  const size_t n = cards.size();
  float step = len * 1.06f;
  if (n > 1) step = std::min(step, (span - len) / static_cast<float>(n - 1));
  const float first = opt.from_start ? -span / 2 + len / 2 : -(len + step * static_cast<float>(n - 1)) / 2 + len / 2;
  for (size_t i = 0; i < n; ++i) {
    CardOpt o = opt;
    if (i + 1 < n && step < len) o.hit = step;
    const float d = first + step * static_cast<float>(i);
    card_widget(cards[i], ImVec2(c.x + opt.dir.x * d, c.y + opt.dir.y * d), w, o);
  }
}

// 작은 버튼 하나로 보이는 존(제외). 누르면 펼쳐 본다
void App::zone_button(int p, const char* name, ImVec2 c) {
  const int z = game_.zone(static_cast<uint8_t>(p), name);
  const auto cards = game_.zone_cards(viewer_, z);
  const bool can = std::any_of(cards.begin(), cards.end(), [&](uint32_t hd) { return selectable(hd); });
  const std::string label = zone_label(name) + " " + std::to_string(cards.size()) + "##" + name;
  const ImVec2 size(ImGui::CalcTextSize(label.c_str(), nullptr, true).x + 20, ImGui::GetFrameHeight());
  note_zone(z, c, size.y / kRatio, false);
  ImGui::SetCursorScreenPos(ImVec2(c.x - size.x / 2, c.y - size.y / 2));
  if (can) ImGui::PushStyleColor(ImGuiCol_Button, IM_COL32(50, 110, 200, 255));
  if (ImGui::Button(label.c_str(), size) && !cards.empty()) {
    open_zone_ = z;
    zone_focus_ = true;
  }
  if (can) ImGui::PopStyleColor();
}

void App::card_widget(uint32_t handle, ImVec2 c, float w, const CardOpt& opt) {
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const wx_card_info info = game_.card(viewer_, handle);
  const bool rot = opt.rot || (info.flags & 1);
  const float h = w * kRatio;
  note_card(handle, c, w, rot);
  if (in_flight(handle)) return;  // 날아오는 중: 도착하면 그린다
  draw_card_face(info, c, w, rot, opt.lrig_back);

  const float fs = ImGui::GetFontSize() * 0.8f;
  const ImVec2 box = rot ? ImVec2(h, w) : ImVec2(w, h);  // 화면상 사각형
  if (opt.stats && info.known && (info.type & 0x2))
    badge(dl, fs * 1.1f, ImVec2(c.x, c.y + box.y / 2 - fs * 0.8f), IM_COL32(0, 0, 0, 200), std::to_string(info.power));
  // 장의 루리그: 레벨, 센터는 리미트 합계(센터 + 어시스트, 용어집: リミット). 시그니 파워처럼 카드 아래쪽에
  if (opt.stats && info.known && (info.type & (0x1 | 0x10))) {
    std::string st = "Lv" + std::to_string(info.level);
    if (static_cast<int>(info.zone) == game_.zone(info.controller, "lrig_center")) {
      int32_t total = 0;
      for (const char* z : {"lrig_center", "lrig_assist_left", "lrig_assist_right"}) {
        const auto top = game_.zone_cards(viewer_, game_.zone(info.controller, z));
        if (!top.empty()) total += game_.card(viewer_, top.back()).limit;
      }
      st += wxstr(1029) + std::to_string(total);
    }
    badge(dl, fit_size(fs * 1.1f, st, box.x * 0.85f), ImVec2(c.x, c.y + box.y / 2 - fs * 0.8f), IM_COL32(0, 0, 0, 200), st);
  }
  if (info.n_under)
    badge(dl, fs, ImVec2(c.x + box.x / 2 - fs, c.y - box.y / 2 + fs * 0.8f), IM_COL32(60, 60, 80, 230),
          "+" + std::to_string(info.n_under));

  // 상태: ドライブ状態, 동결(얼음색 테두리는 draw_card_face)
  float state_y = c.y - box.y / 2 + fs * 0.9f;
  for (const auto& [bit, label, col] : {std::tuple(16u, wxstr(1673), IM_COL32(190, 60, 40, 240)), std::tuple(2u, wxstr(1674), IM_COL32(30, 110, 200, 240))})
    if (info.flags & bit) {
      badge(dl, fit_size(fs * 1.2f, label, box.x * 0.8f), ImVec2(c.x, state_y), col, label);
      state_y += fs * 1.6f;
    }
  if (info.n_attached)  // 붙은 카드(【アクセ】)
    badge(dl, fs, ImVec2(c.x - box.x / 2 + fs, c.y - box.y / 2 + fs * 0.8f), IM_COL32(40, 110, 60, 230),
          "@" + std::to_string(info.n_attached));

  // 방금 발동한 카드: 금색으로 빠르게 반짝인다
  if (auto g = glow_until_.find(handle); g != glow_until_.end() && ImGui::GetTime() < g->second) {
    ImVec2 q[4];
    quad(c, w * 1.06f, h * 1.06f, rot, q);
    const float a = 0.55f + 0.45f * std::sin(static_cast<float>(ImGui::GetTime()) * 18);
    dl->AddQuadFilled(q[0], q[1], q[2], q[3], ImGui::GetColorU32(ImVec4(1.0f, 0.85f, 0.3f, 0.18f * a)));
    dl->AddPolyline(q, 4, ImGui::GetColorU32(ImVec4(1.0f, 0.85f, 0.3f, a)), ImDrawFlags_Closed, 4.0f);
  }

  // 효과의 대상이 됐다(MSG_CHOICE): 붉은 테두리로 깜빡이고 「대상」 표시
  if (auto g = target_until_.find(handle); g != target_until_.end() && ImGui::GetTime() < g->second) {
    ImVec2 q[4];
    quad(c, w * 1.08f, h * 1.08f, rot, q);
    const float a = std::sin(static_cast<float>(ImGui::GetTime()) * 12) > 0 ? 1.0f : 0.3f;
    dl->AddPolyline(q, 4, ImGui::GetColorU32(ImVec4(1.0f, 0.3f, 0.3f, a)), ImDrawFlags_Closed, 4.0f);
    badge(dl, fs, ImVec2(c.x, c.y + box.y / 2 - fs * 0.8f), IM_COL32(190, 40, 40, 235), wxstr(1139));
  }

  const bool can = selectable(handle);
  const auto acts = card_actions(handle);
  const bool act = !acts.empty() || !ability_options(handle).empty();
  const auto it = std::find(picks_.begin(), picks_.end(), handle);
  const bool picked = it != picks_.end();
  if (picked || can || act) {
    ImVec2 q[4];
    quad(c, w, h, rot, q);
    const ImU32 col = picked || handle == place_handle_ ? kPick : glow(can ? kSelectGlow : kActGlow);
    dl->AddPolyline(q, 4, col, ImDrawFlags_Closed, 3.0f);
    if (picked)
      badge(dl, fs * 1.2f, c, IM_COL32(200, 110, 20, 240), std::to_string(it - picks_.begin() + 1));
  }

  // 겹쳐 놓았으면 다음 카드에 가려지지 않은 쪽(dir 반대쪽)만 누를 수 있다
  ImVec2 hit_min(c.x - box.x / 2, c.y - box.y / 2), hit_size = box;
  if (opt.hit > 0) {
    if (opt.dir.x != 0) {
      hit_size.x = opt.hit;
      if (opt.dir.x < 0) hit_min.x = c.x + box.x / 2 - opt.hit;
    } else {
      hit_size.y = opt.hit;
      if (opt.dir.y < 0) hit_min.y = c.y + box.y / 2 - opt.hit;
    }
  }
  ImGui::PushID(static_cast<int>(handle));
  auto open_host = [&] {
    open_host_ = handle;
    host_focus_ = true;
  };
  const bool stacked = info.n_under || info.n_attached;
  // 배지는 언제나(고르는 중이어도) 누르면 붙은 카드·밑의 카드를 펼친다. 카드보다 먼저 놓아야 배지가 눌린다
  const ImVec2 bs(fs * 2.0f, fs * 1.6f);
  if (info.n_under) {
    ImGui::SetCursorScreenPos(ImVec2(c.x + box.x / 2 - bs.x, c.y - box.y / 2));
    if (ImGui::InvisibleButton("under", bs)) open_host();
  }
  if (info.n_attached) {
    ImGui::SetCursorScreenPos(ImVec2(c.x - box.x / 2, c.y - box.y / 2));
    if (ImGui::InvisibleButton("attached", bs)) open_host();
  }
  ImGui::SetCursorScreenPos(hit_min);
  if (ImGui::InvisibleButton("card", hit_size)) {
    if (can) {
      click_pick(handle);
    } else if (act) {
      // 할 일이 하나뿐이면 메뉴를 거치지 않는다: 시그니 내기는 바로 존을 밝히고(다시 누르면 취소), 【起】는 바로 전문 창을.
      // 누르는 즉시 진행되는 행동(사용 등)은 메뉴에 남긴다
      const bool again = place_handle_ == handle && ImGui::GetIO().MouseClickedLastCount[0] < 2;
      const bool ability = !ability_options(handle).empty();
      bool play = false, other = false;
      for (const auto& o : acts) (o.kind == WX_ACT_PLAY_SIGNI ? play : other) |= o.kind != WX_ACT_ABILITY;
      place_handle_ = play && !again ? handle : 0;
      if (place_handle_ && !other) close_piles(handle);
      if (other || (play && ability)) {
        menu_handle_ = handle;
        menu_pos_ = ImGui::GetIO().MousePos;
        menu_frame_ = ImGui::GetFrameCount();
      } else if (!play) {
        ability_handle_ = handle;
      }
    } else if (stacked) {
      open_host();
    }
  }
  // 시그니를 끌기 시작했다(목록을 손가락으로 미는 중이면 빼고)
  if (const float far = ImGui::GetFontSize() * 0.6f; !can && !drag_handle_ && !drag_window_ && ImGui::IsItemActive() &&
                                                     ImGui::GetIO().MouseDragMaxDistanceSqr[0] > far * far &&
                                                     std::any_of(acts.begin(), acts.end(), [](const ReqOption& o) { return o.kind == WX_ACT_PLAY_SIGNI; })) {
    place_handle_ = drag_handle_ = handle;
    menu_handle_ = 0;
    close_piles(handle);
  }
  if (item_hovered() && info.known) {
    preview_cid_ = preview_idx_cid_ = info.cid;
    preview_idx_ = info.print;
    preview_handle_ = handle;
    hover_frame_ = ImGui::GetFrameCount();
  }
  ImGui::PopID();
}

void App::draw_card_face(const wx_card_info& c, ImVec2 ctr, float w, bool rot, bool lrig_back) {
  draw_card_face(ImGui::GetWindowDrawList(), c, ctr, w, rot ? kHalfPi : 0.0f, lrig_back);
}

void App::draw_card_face(ImDrawList* dl, const wx_card_info& c, ImVec2 ctr, float w, float ang, bool lrig_back) {
  const float h = w * kRatio;
  ImVec2 q[4];
  quad_angle(ctr, w, h, ang, q);
  const bool rot = std::abs(ang) > 0.3f;
  const Texture& t = c.known ? tex_.card(c.cid, c.print) : Texture{};
  if (t.id) {
    dl->AddImageQuad(t.id, q[0], q[1], q[2], q[3]);
  } else if (c.known) {
    // 그림 없는 카드: 이름만
    dl->AddQuadFilled(q[0], q[1], q[2], q[3], IM_COL32(60, 66, 84, 255));
    if (!rot) {
      const std::string name = game_.db().text_of(c.cid).name;
      const float fs = ImGui::GetFontSize() * 0.75f;
      dl->AddText(ImGui::GetFont(), fs, ImVec2(ctr.x - w / 2 + 4, ctr.y - h / 2 + 4), kText, name.c_str(), nullptr, w - 8);
    }
  } else if (const Texture& back = tex_.skin(lrig_back ? "cover_lrig" : "cover"); back.id) {
    dl->AddImageQuad(back.id, q[0], q[1], q[2], q[3]);
  } else {
    // 뒷면 그림이 없으면 직접 그린다: 메인 덱은 남색, 루리그 덱은 자주색
    dl->AddQuadFilled(q[0], q[1], q[2], q[3], lrig_back ? IM_COL32(70, 30, 80, 255) : IM_COL32(22, 30, 64, 255));
    ImVec2 in[4];
    quad_angle(ctr, w * 0.78f, h * 0.84f, ang, in);
    dl->AddPolyline(in, 4, lrig_back ? IM_COL32(200, 140, 220, 160) : IM_COL32(130, 160, 230, 160), ImDrawFlags_Closed, 1.5f);
    dl->AddCircle(ctr, w * 0.22f, lrig_back ? IM_COL32(200, 140, 220, 200) : IM_COL32(130, 160, 230, 200), 0, 2.0f);
  }
  dl->AddPolyline(q, 4, IM_COL32(0, 0, 0, 200), ImDrawFlags_Closed, 1.0f);
  if (c.flags & 2) {  // 동결
    dl->AddQuadFilled(q[0], q[1], q[2], q[3], IM_COL32(80, 170, 255, 90));
    dl->AddPolyline(q, 4, IM_COL32(150, 230, 255, 255), ImDrawFlags_Closed, std::max(3.0f, w * 0.05f));
  }
}

// 더미를 펼쳐 보는 창
void App::draw_zone_window() {
  if (open_zone_ < 0 || open_zone_ >= static_cast<int>(game_.zones().size())) return;
  const ZoneMeta& zm = game_.zones()[open_zone_];
  bool open = true;
  const ImVec2 ds = ImGui::GetIO().DisplaySize;
  ImGui::SetNextWindowSize(ImVec2(ds.x * (portrait() ? 0.96f : 0.45f), ds.y * 0.45f), ImGuiCond_Appearing);
  ImGui::SetNextWindowPos(ImVec2(ds.x * 0.5f, ds.y * 0.5f), ImGuiCond_Appearing, ImVec2(0.5f, 0.5f));
  if (zone_focus_) ImGui::SetNextWindowFocus();  // 이미 열려 있어도 다시 누르면 맨 앞으로
  zone_focus_ = false;
  const std::string title = "P" + std::to_string(zm.owner + 1) + " " + zone_label(zm.name) + "###zone";
  if (ImGui::Begin(title.c_str(), &open, ImGuiWindowFlags_NoCollapse)) {
    const auto all = game_.zone_cards(viewer_, open_zone_);
    draw_thumbs(std::vector<uint32_t>(all.rbegin(), all.rend()), px(90.0f));  // 위(마지막) 카드부터
    if (all.empty()) ImGui::TextDisabled(wxstr(1138));
  }
  ImGui::End();
  if (!open) open_zone_ = -1;
}

void App::draw_host_window() {
  if (!open_host_) return;
  const auto attached = game_.hosted(viewer_, open_host_, true);
  auto under = game_.hosted(viewer_, open_host_, false);
  if (attached.empty() && under.empty()) {  // 장을 떠났거나 다 없어졌다
    open_host_ = 0;
    return;
  }
  bool open = true;
  const ImVec2 ds = ImGui::GetIO().DisplaySize;
  ImGui::SetNextWindowSize(ImVec2(ds.x * (portrait() ? 0.96f : 0.35f), ds.y * 0.4f), ImGuiCond_Appearing);
  ImGui::SetNextWindowPos(ImVec2(ds.x * 0.5f, ds.y * 0.5f), ImGuiCond_Appearing, ImVec2(0.5f, 0.5f));
  if (host_focus_) ImGui::SetNextWindowFocus();
  host_focus_ = false;
  const std::string title = game_.card_label(viewer_, open_host_) + "###host";
  if (ImGui::Begin(title.c_str(), &open, ImGuiWindowFlags_NoCollapse)) {
    if (!attached.empty()) {
      ImGui::Text(wxstr(1137), static_cast<int>(attached.size()));
      draw_thumbs(attached, px(90.0f));
    }
    if (!under.empty()) {
      ImGui::Text(wxstr(1136), static_cast<int>(under.size()));
      std::reverse(under.begin(), under.end());  // 위 카드부터
      draw_thumbs(under, px(90.0f));
    }
  }
  ImGui::End();
  if (!open) open_host_ = 0;
}

// 카드 그림을 창 폭에 맞춰 줄지어 놓는다. 누르면 장의 카드와 똑같이 동작한다
void App::draw_thumbs(const std::vector<uint32_t>& cards, float w) {
  const float h = w * kRatio, pad = 8.0f;
  const int per_row = std::max(1, static_cast<int>((ImGui::GetContentRegionAvail().x + pad) / (w + pad)));
  const ImVec2 o = ImGui::GetCursorScreenPos();
  for (size_t i = 0; i < cards.size(); ++i) {
    const int col = static_cast<int>(i) % per_row, row = static_cast<int>(i) / per_row;
    card_widget(cards[i], ImVec2(o.x + col * (w + pad) + w / 2, o.y + row * (h + pad) + h / 2), w, CardOpt{});
  }
  const int rows = (static_cast<int>(cards.size()) + per_row - 1) / per_row;
  ImGui::SetCursorScreenPos(o);
  ImGui::Dummy(ImVec2(per_row * (w + pad), std::max(1, rows) * (h + pad)));
}

bool App::option_card(uint32_t handle, float w) {
  const wx_card_info info = game_.card(viewer_, handle);
  const float h = w * kRatio;
  const ImVec2 o = ImGui::GetCursorScreenPos();
  ImGui::PushID(static_cast<int>(handle));
  const bool pressed = ImGui::InvisibleButton("opt", ImVec2(w, h));
  const bool hovered = item_hovered();
  ImGui::PopID();
  const ImVec2 c(o.x + w / 2, o.y + h / 2);
  draw_card_face(info, c, w, false, false);
  if (hovered) {
    ImGui::GetWindowDrawList()->AddRect(o, ImVec2(o.x + w, o.y + h), kPick, 6.0f, 0, 3.0f);
    if (info.known) {
      preview_cid_ = preview_idx_cid_ = info.cid;
      preview_idx_ = info.print;
      preview_handle_ = handle;
      hover_frame_ = ImGui::GetFrameCount();
    }
  }
  return pressed;
}

void App::desc_text(uint32_t desc, float width) {
  const std::string t = desc ? game_.db().desc_text(desc) : std::string();
  if (!t.empty()) rich_text(t, width, IM_COL32(200, 205, 220, 255));
}

namespace {
// 줄바꿈 단위: 공백 하나, 줄바꿈, 일본어·한자·전각 기호 한 글자, 그 밖(한국어·영문)은 공백까지 한 단어
bool cjk_unit(unsigned cp) {
  const bool hangul = (cp >= 0xAC00 && cp <= 0xD7A3) || (cp >= 0x1100 && cp <= 0x11FF) || (cp >= 0x3130 && cp <= 0x318F);
  return cp >= 0x2E80 && !hangul;
}
unsigned next_cp(const std::string& s, size_t& i) {
  const unsigned char c = static_cast<unsigned char>(s[i]);
  const size_t n = c < 0x80 ? 1 : c < 0xE0 ? 2 : c < 0xF0 ? 3 : 4;
  unsigned cp = n == 1 ? c : c & (0xFF >> (n + 1));
  for (size_t k = 1; k < n && i + k < s.size(); ++k) cp = (cp << 6) | (static_cast<unsigned char>(s[i + k]) & 0x3F);
  i = std::min(s.size(), i + n);  // 끝이 잘린 글자
  return cp;
}
// 조사(을/를·이/가·은/는·과/와·으로/로, 어느 쪽을 써도 된다): 이름의 마지막 한글 받침으로 고른다.
// 끝의 기호(†·）·★·공백 등)는 건너뛰고, 영문·숫자·가나·한자로 끝나면 읽는 법을 몰라 「을(를)」처럼 둘 다
std::string josa(const std::string& name, const std::string& p) {
  static const std::pair<const char*, const char*> kPairs[] = {{"을", "를"}, {"이", "가"}, {"은", "는"}, {"과", "와"}, {"으로", "로"}};  // wxstr 제외: 한국어 조사
  const auto pr = std::find_if(std::begin(kPairs), std::end(kPairs), [&](const auto& k) { return p == k.first || p == k.second; });
  if (pr == std::end(kPairs)) return p;
  int jong = -1;  // 마지막으로 읽을 수 있는 글자의 받침(0 = 없음), -1 = 모름
  for (size_t i = 0; i < name.size();) {
    const unsigned c = next_cp(name, i);
    if (c >= 0xAC00 && c <= 0xD7A3) jong = static_cast<int>((c - 0xAC00) % 28);
    else if ((c < 0x80 && std::isalnum(static_cast<int>(c))) || (c >= 0xC0 && c < 0x250) || (c >= 0x3040 && c <= 0x30FF) ||
             (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0xFF10 && c <= 0xFF5A && std::isalnum(static_cast<int>(c - 0xFEE0))))
      jong = -1;
  }
  const bool ro = std::string(pr->second) == "로";  // wxstr 제외
  if (jong < 0) return ro ? "(으)로" : std::string(pr->first) + "(" + pr->second + ")";  // wxstr 제외
  if (ro) return jong == 0 || jong == 8 ? "로" : "으로";  // ㄹ 받침은 「로」. wxstr 제외
  return jong ? pr->first : pr->second;
}
}  // namespace

std::string App::dialogue(const std::string& key, const std::vector<std::pair<std::string, std::string>>& args) {
  if (dialogue_for_ != sd_) {
    dialogue_for_ = sd_;
    dialogue_.clear();
    const std::filesystem::path p = std::filesystem::path(wxtest::data_dir()) / "sd" / "dialogue" /
                                    std::filesystem::path(sd_).stem().concat(".txt");
    std::ifstream in(p, std::ios::binary);
    std::string line;
    auto trim = [](std::string s) {
      const size_t a = s.find_first_not_of(" \t\r"), b = s.find_last_not_of(" \t\r");
      return a == std::string::npos ? std::string() : s.substr(a, b - a + 1);
    };
    while (std::getline(in, line)) {
      if (line.rfind("\xEF\xBB\xBF", 0) == 0) line.erase(0, 3);  // BOM
      const size_t eq = line.find('=');
      if (line.empty() || line[0] == '#' || eq == std::string::npos) continue;
      dialogue_[trim(line.substr(0, eq))] = trim(line.substr(eq + 1));
    }
  }
  auto it = dialogue_.find(key);
  if (it == dialogue_.end() || it->second.empty()) return {};
  // {이름} → 값, {이름|조사} → 값 + 받침에 맞춘 조사. 모르는 이름은 그대로 둔다
  const std::string& s = it->second;
  std::string out;
  for (size_t i = 0; i < s.size();) {
    const size_t close = s[i] == '{' ? s.find('}', i) : std::string::npos;
    const std::string tag = close == std::string::npos ? std::string() : s.substr(i + 1, close - i - 1);
    const size_t bar = tag.find('|');
    const auto arg = std::find_if(args.begin(), args.end(), [&](const auto& a) { return a.first == tag.substr(0, bar); });
    if (close == std::string::npos || arg == args.end()) {
      out += s[i++];
      continue;
    }
    out += arg->second;
    if (bar != std::string::npos) out += josa(arg->second, tag.substr(bar + 1));
    i = close + 1;
  }
  return out;
}

ImVec2 App::rich_text_at(ImDrawList* dl, ImVec2 pos, const std::string& text, float width, ImU32 col, bool draw) {
  ImFont* font = ImGui::GetFont();
  const float fs = ImGui::GetFontSize();
  const float line_h = fs + ImGui::GetStyle().ItemSpacing.y * 0.5f;
  const float icon_h = fs * 1.1f;
  if (!col) col = ImGui::GetColorU32(ImGuiCol_Text);
  float x = 0, y = 0, max_x = 0;
  auto newline = [&] {
    max_x = std::max(max_x, x);
    x = 0;
    y += line_h;
  };
  auto put_text = [&](const char* b, const char* e) {
    const float w = font->CalcTextSizeA(fs, FLT_MAX, 0.0f, b, e).x;
    if (x > 0 && x + w > width) {
      newline();
      if (*b == ' ') return;  // 줄 맨 앞 공백은 버린다
    }
    if (draw) dl->AddText(font, fs, ImVec2(pos.x + x, pos.y + y), col, b, e);
    x += w;
  };
  for (const auto& seg : icons_.split(text)) {
    if (!seg.image.empty()) {
      const Texture& t = tex_.path(seg.image);
      if (t.id) {
        const float w = icon_h * t.w / std::max(1, t.h);
        const float small = fs * 0.75f;
        const float cw = seg.count.empty() ? 0.0f : icon_count(dl, 0, 0, small, seg.count, false);
        if (x > 0 && x + w + cw > width) newline();
        const float top = pos.y + y + (fs - icon_h) * 0.5f;
        if (draw) dl->AddImage(t.id, ImVec2(pos.x + x, top), ImVec2(pos.x + x + w, top + icon_h));
        // 《白×2》: 실제 카드처럼 아이콘 오른쪽 아래에 작은 수
        if (!seg.count.empty()) icon_count(dl, pos.x + x + w, top + icon_h, small, seg.count, draw);
        x += w + cw + 1;
        continue;
      }
    }
    const std::string& s = seg.text;
    size_t i = 0;
    while (i < s.size()) {
      const size_t start = i;
      const unsigned cp = next_cp(s, i);
      if (cp == '\n') {
        newline();
        continue;
      }
      if (cp != ' ' && !cjk_unit(cp))
        while (i < s.size()) {  // 단어 끝까지
          size_t j = i;
          const unsigned c2 = next_cp(s, j);
          if (c2 == ' ' || c2 == '\n' || cjk_unit(c2)) break;
          i = j;
        }
      // 한 줄보다 긴 단어는 글자 단위로 자른다
      if (font->CalcTextSizeA(fs, FLT_MAX, 0.0f, s.data() + start, s.data() + i).x > width && i - start > 4) {
        i = start;
        next_cp(s, i);
      }
      put_text(s.data() + start, s.data() + i);
    }
  }
  max_x = std::max(max_x, x);
  return ImVec2(max_x, y + line_h);
}

void App::rich_text(const std::string& text, float width, ImU32 col) {
  if (width <= 0) width = ImGui::GetContentRegionAvail().x;
  const ImVec2 at = ImGui::GetCursorScreenPos();
  const ImVec2 size = rich_text_at(ImGui::GetWindowDrawList(), at, text, width, col);
  ImGui::Dummy(size);
}

void App::source_label(uint32_t handle) {
  const wx_card_info info = game_.card(viewer_, handle);
  ImGui::TextColored(ImVec4(0.95f, 0.8f, 0.45f, 1), "「%s」", game_.card_label(viewer_, handle).c_str());
  if (item_hovered() && info.known) {
    preview_cid_ = preview_idx_cid_ = info.cid;
    preview_idx_ = info.print;
    preview_handle_ = handle;
  }
}

bool App::text_button(const char* id, const std::string& text, float width) {
  const ImVec2 pad = ImGui::GetStyle().FramePadding;
  const ImVec2 at = ImGui::GetCursorScreenPos(), ts = rich_text_at(nullptr, ImVec2(0, 0), text, width - pad.x * 2, 0, false);
  const bool pressed = ImGui::Button(id, ImVec2(width, ts.y + pad.y * 2));
  rich_text_at(ImGui::GetWindowDrawList(), ImVec2(at.x + pad.x, at.y + pad.y), text, width - pad.x * 2, ImGui::GetColorU32(ImGuiCol_Text));
  return pressed;
}

// 【起】 능력 고르기: 누른 카드 옆에 능력 전문을 늘어놓고, 문장을 누르면 발동한다. 하나뿐이어도 띄운다(전문 확인)
void App::draw_ability_picker() {
  if (!ability_handle_) return;
  const auto abilities = ability_options(ability_handle_);
  if (abilities.empty()) {  // 요청이 바뀌어 더 발동할 수 없다
    ability_handle_ = 0;
    return;
  }
  const ImVec2 ds = ImGui::GetIO().DisplaySize;
  ImVec2 at(field_center_.x, field_center_.y - 30), pivot(0.5f, 1.0f);
  if (const auto s = card_spot_.find(ability_handle_); s != card_spot_.end()) {
    const ImVec2 c = s->second.c;
    const float half = s->second.w * kRatio / 2 + 8;
    if (portrait()) {  // 위나 아래(넓은 쪽)
      const bool up = c.y > ds.y / 2;
      at = ImVec2(ds.x / 2, c.y + (up ? -half : half));
      pivot = ImVec2(0.5f, up ? 1.0f : 0.0f);
    } else {  // 옆. 높이 비율로 맞추면 위아래로 넘치지 않는다
      const bool left = c.x > ds.x * 0.6f;
      at = ImVec2(c.x + (left ? -half : half), c.y);
      pivot = ImVec2(left ? 1.0f : 0.0f, c.y / ds.y);
    }
  }
  ImGui::SetNextWindowPos(at, ImGuiCond_Always, pivot);
  ImGui::SetNextWindowFocus();
  ImGui::PushStyleColor(ImGuiCol_WindowBg, IM_COL32(24, 28, 40, 255));
  ImGui::Begin(wxstr(1135), nullptr,
               ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoSavedSettings | ImGuiWindowFlags_NoMove);
  ImGui::PopStyleColor();
  if (ability_handle_ == kPlayerAbility) ImGui::TextColored(ImVec4(0.95f, 0.8f, 0.45f, 1), "%s", wxstr(1134));
  else source_label(ability_handle_);
  ImGui::TextDisabled("%s", wxstr(1133));
  for (size_t i = 0; i < abilities.size(); ++i) {
    const ReqOption& o = abilities[i];
    ImGui::PushID(static_cast<int>(i));
    ImGui::Separator();
    // 문장이 적힌 카드와 발동하는 카드가 다르면(키가 준 능력, 같은 카드가 된 시그니) 어느 쪽인지 적는다
    const uint32_t from = o.desc / 32;
    if (o.handle && o.handle != ability_handle_)
      ImGui::TextDisabled(wxstr(1654), game_.card_label(viewer_, o.handle).c_str());
    else if (o.handle && from && from != game_.card(viewer_, o.handle).cid)
      ImGui::TextDisabled(wxstr(1653), game_.db().text_of(from).name.c_str());
    std::string text = o.desc ? game_.db().desc_text(o.desc) : std::string();
    if (text.empty()) text = "【起】 " + std::to_string(i + 1);
    const bool pressed = text_button("##ability", text, px(440.0f));
    ImGui::PopID();
    if (pressed) {
      close_piles(ability_handle_);
      ability_handle_ = 0;
      picks_.clear();
      game_.respond({o.value});
      break;
    }
  }
  ImGui::Separator();
  if (ImGui::Button(wxstr(1077), ImVec2(px(140), 0))) ability_handle_ = 0;
  const bool hovered = ImGui::IsWindowHovered(ImGuiHoveredFlags_ChildWindows | ImGuiHoveredFlags_AllowWhenBlockedByActiveItem);
  ImGui::End();
  if (!hovered && ImGui::IsMouseClicked(0)) ability_handle_ = 0;  // 바깥을 누르면 닫는다(여는 클릭은 뗄 때라 걸리지 않는다)
}

void App::draw_drag() {
  if (!drag_handle_) return;
  if (!ImGui::IsMouseDown(0) || place_handle_ != drag_handle_) {  // 놓았다. 존이 아닌 데 놓으면 존은 계속 빛난다(눌러서 낼 수 있다)
    drag_handle_ = 0;
    return;
  }
  const auto s = card_spot_.find(drag_handle_);
  const float w = s != card_spot_.end() ? std::min(s->second.w, px(110.0f)) : px(90.0f);
  draw_card_face(ImGui::GetForegroundDrawList(), game_.card(viewer_, drag_handle_), ImGui::GetIO().MousePos, w, 0.06f, false);
}

// 카드를 눌렀을 때 뜨는 행동 메뉴
void App::draw_action_menu() {
  if (!menu_handle_) return;
  const auto acts = card_actions(menu_handle_);
  if (acts.empty()) {
    menu_handle_ = 0;
    return;
  }
  const ImVec2 ds = ImGui::GetIO().DisplaySize;
  const bool tall = portrait();
  ImGui::SetNextWindowPos(menu_pos_, 0, tall ? ImVec2(menu_pos_.x > ds.x / 2 ? 1.0f : 0.0f, menu_pos_.y > ds.y / 2 ? 1.0f : 0.0f) : ImVec2(0, 0));
  if (tall) ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, ImVec2(px(8), px(18)));
  ImGui::SetNextWindowFocus();
  ImGui::SetNextWindowBgAlpha(1);  // 카드 그림 위에 뜬다
  ImGui::Begin("##act", nullptr,
               ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoMove |
                   ImGuiWindowFlags_NoSavedSettings);
  ImGui::TextDisabled("%s", game_.card_label(viewer_, menu_handle_).c_str());
  ImGui::Separator();
  bool ability_item = false;
  for (const auto& o : acts) {
    std::string label;
    switch (o.kind) {
      case WX_ACT_PLAY_SIGNI:
        continue;  // 카드를 누를 때 이미 낼 수 있는 존이 빛난다
      case WX_ACT_USE: label = wxstr(1130); break;
      case WX_ACT_ABILITY:
        // 【起】 능력은 하나여도 고르기 창에서 전문을 보고 발동한다
        if (ability_item) continue;
        ability_item = true;
        if (ImGui::Selectable(wxstr(1129))) {
          ability_handle_ = menu_handle_;
          menu_handle_ = 0;
        }
        continue;
      case WX_ACT_GROW: label = wxstr(1128); break;
      case WX_ACT_KEY: label = wxstr(1127); break;
      case WX_ACT_RESONA: label = wxstr(1126); break;
      default: label = action_label(o); break;
    }
    label += "##" + std::to_string(o.value);
    if (menu_handle_ && ImGui::Selectable(label.c_str())) {
      close_piles(menu_handle_);
      menu_handle_ = 0;
      picks_.clear();
      game_.respond({o.value});
      break;
    }
  }
  // 항목을 누르는 순간 그 항목이 활성이 되어 기본 판정은 「안 올라가 있음」이 된다. 그래서 막혀 있어도 센다
  const bool hovered =
      ImGui::IsWindowHovered(ImGuiHoveredFlags_ChildWindows | ImGuiHoveredFlags_AllowWhenBlockedByActiveItem);
  ImGui::End();
  if (tall) ImGui::PopStyleVar();
  // 바깥을 누르면 닫는다(메뉴를 연 클릭은 빼고)
  if (menu_handle_ && !hovered && ImGui::IsMouseClicked(0) && ImGui::GetFrameCount() != menu_frame_) menu_handle_ = 0;
}

// ── 이동 연출 ──
// 유프로처럼 카드가 원래 자리에서 새 자리로 날아간다. 화면 재생 줄(Game::play)에서 이동을 꺼내면 그 카드를 날리고,
// 다 도착할 때까지 다음 메시지를 꺼내지 않는다(요청도 그동안 안 보인다). 이어진 이동은 조금씩 늦게 출발하며 같이 날린다.
// 자리는 지난 프레임에 그린 카드·존 자리를 쓴다. 어느 쪽 자리도 모르면(그리지 않는 존) 바로 놓는다

namespace {
constexpr float kFlyTime = 0.28f;  // 한 장이 날아가는 시간(초, 속도 100%)
constexpr float kStagger = 0.07f;  // 이어진 이동의 출발 간격
constexpr int kMaxGroup = 12;      // 같이 날리는 이동 수
}  // namespace

void App::note_card(uint32_t handle, ImVec2 c, float w, bool rot) { card_spot_[handle] = Spot{c, w, rot ? kHalfPi : 0.0f}; }

void App::note_zone(int zone, ImVec2 c, float w, bool rot) {
  if (zone >= 0) zone_spot_[zone] = Spot{c, w, rot ? kHalfPi : 0.0f};
}

float App::fly_time() const { return kFlyTime * 100.0f / static_cast<float>(std::max(10, move_speed_)); }

bool App::in_flight(uint32_t handle) const {
  const double now = ImGui::GetTime();
  const float dur = fly_time();
  return std::any_of(flights_.begin(), flights_.end(), [&](const Flight& f) { return f.handle == handle && now < f.t0 + dur; });
}

void App::update_moves() {
  const int frame = ImGui::GetFrameCount();
  // 지난 프레임에 그린 자리를 쓴다. 장을 그리지 않은 프레임(넘기기 화면 등)을 건너왔으면 버린다
  card_spot_prev_.swap(card_spot_);
  zone_spot_prev_.swap(zone_spot_);
  card_spot_.clear();
  zone_spot_.clear();
  if (spot_frame_ != frame - 1) {
    card_spot_prev_.clear();
    zone_spot_prev_.clear();
    flights_.clear();
  }
  spot_frame_ = frame;
  if (game_.animate() != move_anim_) game_.set_animate(move_anim_);
  const int view = game_.shown_view(viewer_);
  for (int v = 0; v < 3; ++v)
    if (v != view) game_.flush(v);  // 보지 않는 뷰는 바로
  const double now = ImGui::GetTime();
  const float dur = fly_time();
  for (Flight& f : flights_)
    if (f.sound && now >= f.t0) {
      sounds_.play(f.sound);
      f.sound = nullptr;
    }
  std::erase_if(flights_, [&](const Flight& f) { return now >= f.t0 + dur; });
  if (!flights_.empty()) return;
  if (zone_spot_prev_.empty()) return;  // 장을 아직 안 그렸다. 자리를 안 뒤에 꺼낸다
  const float gap = kStagger * dur / kFlyTime;
  const auto& zs = game_.zones();
  auto lrig_zone = [&](uint16_t z) { return z < zs.size() && zs[z].name.rfind("lrig", 0) == 0; };
  int group = 0;
  MoveFx mv;
  while (game_.play(view, mv)) {
    if (mv.new_handle && mv.from != mv.to) {
      Flight f;
      f.handle = mv.new_handle;
      f.to = mv.to;
      if (auto it = card_spot_prev_.find(mv.old_handle); it != card_spot_prev_.end()) f.from = it->second;
      else if (auto z = zone_spot_prev_.find(mv.from); z != zone_spot_prev_.end()) f.from = z->second;
      else f.handle = 0;
      if (f.handle) {
        f.lrig_back = lrig_zone(mv.from) || lrig_zone(mv.to);  // 모르는 카드가 루리그 덱 쪽을 오가면 루리그 뒷면
        f.t0 = now + gap * static_cast<float>(group++);
        f.sound = mv.sound;
        if (f.t0 <= now && f.sound) {
          sounds_.play(f.sound);
          f.sound = nullptr;
        }
        flights_.push_back(f);
        mv.sound = nullptr;
      }
    }
    if (mv.sound) sounds_.play(mv.sound);  // 날아가지 않는 이동(자리를 모름 등)은 바로
    if (group > 0 && (group >= kMaxGroup || !game_.next_is_move(view))) break;
  }
}

void App::draw_moves() {
  ImDrawList* dl = ImGui::GetForegroundDrawList();
  const double now = ImGui::GetTime();
  const float dur = fly_time();
  for (Flight& f : flights_) {
    Spot to;
    if (auto it = card_spot_.find(f.handle); it != card_spot_.end()) to = it->second;
    else if (auto z = zone_spot_.find(f.to); z != zone_spot_.end()) to = z->second;
    else {
      f.t0 = now - dur;  // 도착할 자리가 화면에 없다: 바로 끝낸다
      continue;
    }
    const float t = std::clamp(static_cast<float>(now - f.t0) / dur, 0.0f, 1.0f);
    const float e = 1 - (1 - t) * (1 - t) * (1 - t);  // 빨리 출발해 천천히 놓인다
    const ImVec2 c(f.from.c.x + (to.c.x - f.from.c.x) * e, f.from.c.y + (to.c.y - f.from.c.y) * e);
    const float lift = 1 + 0.12f * std::sin(e * 3.14159f);  // 날아가는 동안 살짝 들린다
    const float w = (f.from.w + (to.w - f.from.w) * e) * lift;
    const float ang = f.from.ang + (to.ang - f.from.ang) * e;
    ImVec2 q[4];
    quad_angle(ImVec2(c.x + 3, c.y + 4), w, w * kRatio, ang, q);
    dl->AddQuadFilled(q[0], q[1], q[2], q[3], IM_COL32(0, 0, 0, 90));  // 그림자
    draw_card_face(dl, game_.card(viewer_, f.handle), c, w, ang, f.lrig_back);
  }
}

// ── 연출 ──

// 쌓인 사건을 꺼낸다. 지금 시점 것만 쓰고 다른 뷰 것은 버린다(시점을 바꿨을 때 지난 것이 몰려 나오지 않게).
// 한꺼번에 여러 개(되돌리기·관전 따라잡기)면 그림은 마지막 것만
void App::update_fx() {
  std::vector<FxEvent> ev = game_.take_fx(viewer_);
  if (!game_.remote())
    for (int v = 0; v < 4; ++v)
      if (v != viewer_) game_.take_fx(v);
  const double now = ImGui::GetTime();
  // 효과음: 한꺼번에 아주 많이 오면(관전 따라잡기·리플레이 건너뛰기) 틀지 않는다. 같은 자리가 몰리면 Sounds가 한 번만 튼다
  const auto n_sound = std::count_if(ev.begin(), ev.end(), [](const FxEvent& f) { return f.kind == FxEvent::Sound; });
  auto card_name = [&](uint32_t cid) { return cid ? game_.db().text_of(cid).name : std::string(wxstr(1118)); };
  for (const FxEvent& f : ev) {
    if (f.kind == FxEvent::Sound) {
      if (n_sound <= 24) sounds_.play(f.sound);
      continue;
    }
    if (f.kind == FxEvent::FirstPlayer) {
      // 대전이 이미 시작된 뒤(관전 중간 입장)에는 보여 주지 않는다
      if (game_.model(viewer_).game().turn_count == 0) {
        coin_t0_ = now;
        coin_first_ = f.who;
        sounds_.play("toss");
      }
      continue;
    }
    if (f.kind == FxEvent::Choice) {
      // 대상: 장의 그 카드에 깜빡이는 테두리. 모드·선언: 알아서 사라지는 알림
      for (uint32_t h : f.targets) target_until_[h] = now + 1.8;
      // SD 캐릭터를 골랐으면 양쪽의 대상·모드·선언을 모두 그 말풍선에(알림 창 설정과 상관없이)
      if (!sd_.empty() && !portrait()) {
        Toast t{f.who, f.cid, {}, now};
        std::string targets, modes;
        for (uint32_t c : f.target_cids) targets += (targets.empty() ? "" : ", ") + card_name(c);
        for (uint32_t d : f.modes)
          if (const std::string s = game_.db().desc_text(d); !s.empty()) modes += (modes.empty() ? "" : "\n") + s;
        // 대사 파일에 그 key가 있으면 그 문장 하나, 없으면 「대상: 「…」」·모드·「선언: …」
        const std::string key = std::string(!f.targets.empty() ? "target" : !f.modes.empty() ? "mode" : "declare") +
                                (f.who == viewer_ ? "_me" : "_opp");
        t.body = dialogue(key, {{"card", card_name(f.cid)}, {"target", targets}, {"mode", modes}, {"value", f.declared}});
        t.said = !t.body.empty();
        if (!t.said) {
          if (!f.targets.empty()) {
            t.body = wxstr(1476);
            for (uint32_t c : f.target_cids) t.body += " 「" + card_name(c) + "」";
          }
          if (!modes.empty()) t.body += (t.body.empty() ? "" : "\n") + modes;
          if (!f.declared.empty()) t.body += (t.body.empty() ? "" : "\n") + (wxstr(1125) + f.declared);
        }
        if (!t.body.empty()) speech_.push_back(std::move(t));
        if (speech_.size() > 4) speech_.erase(speech_.begin());
        continue;
      }
      const bool pop = choice_mode_ == 2 || (choice_mode_ == 1 && f.who != viewer_);
      if (pop && (!f.modes.empty() || !f.declared.empty())) {
        Toast t{f.who, f.cid, {}, now};
        for (uint32_t d : f.modes)
          if (const std::string s = game_.db().desc_text(d); !s.empty()) t.body += (t.body.empty() ? "" : "\n") + s;
        if (!f.declared.empty()) t.body += (t.body.empty() ? "" : "\n") + (wxstr(1125) + f.declared);
        if (!t.body.empty()) toasts_.push_back(std::move(t));
        if (toasts_.size() > 3) toasts_.erase(toasts_.begin());
      }
      continue;
    }
    if (f.handle) glow_until_[f.handle] = now + 1.4;
    // 발동 대사는 대사 파일에 activate_me·activate_opp가 있을 때만
    if (!sd_.empty() && !portrait())
      if (std::string s = dialogue(f.who == viewer_ ? "activate_me" : "activate_opp", {{"card", card_name(f.cid)}}); !s.empty()) {
        speech_.push_back(Toast{f.who, f.cid, std::move(s), now, true});
        if (speech_.size() > 4) speech_.erase(speech_.begin());
      }
    const bool show =fx_mode_ == 2 || (fx_mode_ == 1 && f.who != viewer_);
    if (show && f.cid) flash_ = Flash{f.cid, std::max<int>(1, game_.card(viewer_, f.handle).print), f.who, now};
  }
  std::erase_if(glow_until_, [&](const auto& kv) { return kv.second < now; });
  std::erase_if(target_until_, [&](const auto& kv) { return kv.second < now; });
}

void App::draw_fx() {
  ImDrawList* dl = ImGui::GetForegroundDrawList();
  const double now = ImGui::GetTime();
  const ImVec2 c = field_center_;
  const float fh = field_max_.y - field_min_.y, fw = field_max_.x - field_min_.x;
  // 코인토스: 1.3초 돌다가 선공 쪽 면으로 멈추고, 결과를 보여 준 뒤 사라진다
  if (coin_t0_ >= 0) {
    const float t = static_cast<float>(now - coin_t0_);
    constexpr float kSpin = 1.3f, kEnd = 2.8f;
    if (t > kEnd) {
      coin_t0_ = -1;
    } else {
      const float alpha = t > kEnd - 0.4f ? (kEnd - t) / 0.4f : 1.0f;
      dl->AddRectFilled(field_min_, field_max_, IM_COL32(0, 0, 0, static_cast<int>(110 * alpha)));
      const float r = std::min(fw, fh) * 0.09f;
      float sx = 1;
      int face = coin_first_;
      if (t < kSpin) {
        const float ang = t * 16.0f;
        sx = std::abs(std::cos(ang));
        face = std::cos(ang) >= 0 ? 0 : 1;
      }
      const ImVec4 gold(0.95f, 0.78f, 0.3f, alpha), silver(0.78f, 0.82f, 0.9f, alpha);
      const ImU32 col = ImGui::GetColorU32(face == 0 ? gold : silver);
      const ImU32 edge = ImGui::GetColorU32(ImVec4(0.25f, 0.2f, 0.1f, alpha));
      const ImVec2 rad(std::max(1.0f, r * sx), r);
      dl->AddEllipseFilled(c, rad, col, 0, 48);
      dl->AddEllipse(c, rad, edge, 0, 48, 3.0f);
      if (sx > 0.35f) text_center(dl, r * 0.9f * sx, c, edge, face == 0 ? "P1" : "P2");
      const float fs = ImGui::GetFontSize() * 1.6f;
      const ImU32 tc = ImGui::GetColorU32(ImVec4(1, 1, 1, alpha));
      std::string msg = wxstr(1124);
      if (t >= kSpin) msg = "P" + std::to_string(coin_first_ + 1) + wxstr(1123) + (coin_first_ == viewer_ ? wxstr(1122) : wxstr(1121));
      text_center(dl, fs, ImVec2(c.x, c.y + r + fs), tc, msg);
    }
  }
  // 모드·선언 알림: 장 위쪽 가운데에 쌓이고, 3초쯤 뒤 알아서 사라진다
  {
    constexpr float kFadeIn = 0.15f, kHold = 2.6f, kEnd = 3.0f;
    std::erase_if(toasts_, [&](const Toast& t) { return now - t.t0 > kEnd; });
    const float width = std::min(fw * (portrait() ? 0.9f : 0.55f), ImGui::GetFontSize() * 28), pad = 8;
    float y = field_min_.y + fh * 0.04f;
    for (const Toast& t : toasts_) {
      const float e = static_cast<float>(now - t.t0);
      const float alpha = e < kFadeIn ? e / kFadeIn : e > kHold ? 1.0f - (e - kHold) / (kEnd - kHold) : 1.0f;
      const std::string head = std::string(t.who == viewer_ ? wxstr(1120) : wxstr(1119)) + " · " +
                               (t.cid ? game_.db().text_of(t.cid).name : std::string(wxstr(1118)));
      const ImVec2 hs = rich_text_at(dl, ImVec2(0, 0), head, width, 0, false);
      const ImVec2 bs = rich_text_at(dl, ImVec2(0, 0), t.body, width, 0, false);
      const ImVec2 a(c.x - width / 2 - pad, y), b(c.x + width / 2 + pad, y + hs.y + bs.y + 2 + pad * 2);
      dl->AddRectFilled(a, b, IM_COL32(12, 14, 22, static_cast<int>(215 * alpha)), 8.0f);
      const ImVec4 edge = t.who == viewer_ ? ImVec4(0.45f, 0.75f, 1.0f, alpha) : ImVec4(1.0f, 0.55f, 0.45f, alpha);
      dl->AddRect(a, b, ImGui::GetColorU32(edge), 8.0f, 0, 2.0f);
      rich_text_at(dl, ImVec2(a.x + pad, a.y + pad), head, width, ImGui::GetColorU32(edge));
      rich_text_at(dl, ImVec2(a.x + pad, a.y + pad + hs.y + 2), t.body, width, ImGui::GetColorU32(ImVec4(1, 1, 1, alpha)));
      y = b.y + 6;
    }
  }
  // 발동한 카드 그림(YGOPro처럼): 살짝 커지며 나타났다가 흐려진다
  if (flash_.t0 >= 0) {
    const float t = static_cast<float>(now - flash_.t0);
    constexpr float kIn = 0.12f, kHold = 0.8f, kEnd = 1.15f;
    if (t > kEnd) {
      flash_.t0 = -1;
    } else {
      const float scale = t < kIn ? 0.75f + 0.25f * t / kIn : 1.0f;
      const float alpha = t > kHold ? 1.0f - (t - kHold) / (kEnd - kHold) : 1.0f;
      const float h = fh * 0.48f * scale, w = h / kRatio;
      const ImVec2 a(c.x - w / 2, c.y - h / 2), b(c.x + w / 2, c.y + h / 2);
      const float pulse = 0.6f + 0.4f * std::sin(t * 20.0f);
      for (int i = 3; i >= 1; --i) {
        const float g = 6.0f * i;
        dl->AddRect(ImVec2(a.x - g, a.y - g), ImVec2(b.x + g, b.y + g),
                    ImGui::GetColorU32(ImVec4(1.0f, 0.82f, 0.3f, alpha * pulse * 0.25f / i)), 10.0f + g, 0, 6.0f);
      }
      if (const Texture& tx = tex_.card_full(flash_.cid, flash_.print); tx.id)
        dl->AddImage(tx.id, a, b, ImVec2(0, 0), ImVec2(1, 1), IM_COL32(255, 255, 255, static_cast<int>(255 * alpha)));
      else
        dl->AddRectFilled(a, b, IM_COL32(60, 66, 84, static_cast<int>(255 * alpha)), 8.0f);
      dl->AddRect(a, b, ImGui::GetColorU32(ImVec4(1.0f, 0.85f, 0.35f, alpha)), 8.0f, 0, 3.0f);
      const float fs = ImGui::GetFontSize() * 1.1f;
      const std::string label = (flash_.who == viewer_ ? wxstr(1117) : wxstr(1116)) + game_.db().text_of(flash_.cid).name;
      const float tw = ImGui::GetFont()->CalcTextSizeA(fs, FLT_MAX, 0, label.c_str()).x;
      const ImVec2 lp(c.x - tw / 2, b.y + 8);
      dl->AddRectFilled(ImVec2(lp.x - 8, lp.y - 4), ImVec2(lp.x + tw + 8, lp.y + fs + 4),
                        IM_COL32(0, 0, 0, static_cast<int>(190 * alpha)), 6.0f);
      dl->AddText(ImGui::GetFont(), fs, lp, ImGui::GetColorU32(ImVec4(1, 0.9f, 0.6f, alpha)), label.c_str());
    }
  }
}

}  // namespace wxframe
