// 온라인 방 화면. CyanPro(EDOPro)의 LAN 창·방 만들기·방 대기 화면을 따른다.
//   방 만들기: 이름·방 이름·비밀번호·포트 → 방 열기 → 대기 화면
//   참가: LAN 방 목록(또는 IP 직접) → 접속 → 대기 화면
//   대기 화면: P1·P2 칸(덱 검사, 준비, 강퇴), 관전자, 덱 검사 설정, 채팅, 대전 시작
#include <imgui.h>

#include <algorithm>
#include <random>

#include "deck_check.h"
#include "view.h"

#include "strings.h"
namespace wxframe {

namespace {

const ImVec4 kGood(0.5f, 0.9f, 0.5f, 1), kBad(1, 0.5f, 0.4f, 1), kWarn(1, 0.8f, 0.3f, 1);

void problems_list(const std::vector<std::string>& problems) {
  if (problems.empty()) {
    ImGui::TextColored(kGood, wxstr(1313));
    return;
  }
  for (const auto& p : problems) ImGui::TextColored(kBad, "· %s", p.c_str());
}

}  // namespace

void App::dev_host(int port) {
  reload_deck_list();
  port_ = port;
  std::snprintf(nick_, sizeof nick_, wxstr(1312));
  host_ = std::make_unique<OnlineHost>(db_, game_);
  if (!host_->open(static_cast<uint16_t>(port), nick_, "", "", online_error_, true, static_cast<uint16_t>(port + 1)))
    host_.reset();
  screen_ = Screen::Host;
  dev_auto_start_ = true;
}

void App::dev_join(const std::string& ip, int port) {
  reload_deck_list();
  std::snprintf(nick_, sizeof nick_, wxstr(1311));
  std::snprintf(ip_, sizeof ip_, "%s", ip.c_str());
  port_ = port;
  online_deck_ = decks_.size() > 1 ? 1 : 0;
  guest_ = std::make_unique<OnlineGuest>(db_, game_);
  std::string text;
  if (guest_->connect(ip, static_cast<uint16_t>(port), nick_, "", false, online_error_) &&
      wxtest::read_deck_text(wxtest::data_dir() + "/decks/" + decks_[online_deck_] + ".json", text))
    guest_->send_deck(text);
  dev_auto_start_ = true;  // 게스트는 덱 검사가 끝나면 바로 준비
  screen_ = Screen::Join;
}

bool App::online() const { return (host_ && host_->is_open()) || (guest_ && (guest_->connected() || guest_->connecting())); }

void App::leave_online() {
  if (host_) host_->close();
  if (guest_) guest_->close();
  host_.reset();
  guest_.reset();
  via_server_ = false;
}

void App::poll_online() {
  if (host_) host_->poll();
  if (guest_) guest_->poll();
  if (finder_) finder_->poll();
}

bool App::deck_combo(const char* id, int& index) {
  bool changed = false;
  const char* cur = index < static_cast<int>(decks_.size()) ? decks_[index].c_str() : "";
  ImGui::SetNextItemWidth(px(260));
  if (ImGui::BeginCombo(id, cur)) {
    for (int i = 0; i < static_cast<int>(decks_.size()); ++i)
      if (row(decks_[i].c_str(), i == index)) {
        index = i;
        changed = true;
      }
    ImGui::EndCombo();
  }
  return changed;
}

void App::draw_chat(float height) {
  const std::vector<ChatLine>* log = host_ ? &host_->chat_log() : guest_ ? &guest_->chat_log() : nullptr;
  ImGui::BeginChild("chat_log", ImVec2(0, height), ImGuiChildFlags_Borders);
  if (log)
    for (const auto& c : *log) {
      ImGui::TextColored(ImVec4(0.55f, 0.8f, 1.0f, 1), "%s:", c.name.c_str());
      ImGui::SameLine();
      ImGui::PushTextWrapPos(0.0f);
      ImGui::TextUnformatted(c.text.c_str());
      ImGui::PopTextWrapPos();
    }
  if (ImGui::GetScrollY() >= ImGui::GetScrollMaxY() - 4) ImGui::SetScrollHereY(1.0f);  // 맨 아래를 보고 있으면 따라간다
  ImGui::EndChild();
  chat_input(-1);
}

bool App::chat_input(float width) {
  // Enter로 보낸 뒤에도 입력 칸에 남는다(YGOPro·CyanPro). 입력 칸 밖에서 Enter를 누르면 입력 칸으로
  if (chat_refocus_ || (!ImGui::GetIO().WantTextInput && ImGui::IsKeyPressed(ImGuiKey_Enter, false))) {
    ImGui::SetKeyboardFocusHere();
    chat_refocus_ = false;
  }
  const bool can = online();
  ImGui::BeginDisabled(!can);
  ImGui::SetNextItemWidth(width);
  const bool enter = ImGui::InputTextWithHint("##chat", can ? wxstr(1310) : wxstr(1309),
                                              chat_input_, sizeof chat_input_, ImGuiInputTextFlags_EnterReturnsTrue);
  ImGui::EndDisabled();
  if (!enter) return false;
  chat_refocus_ = true;
  if (!chat_input_[0]) return false;
  if (host_) host_->chat(chat_input_);
  else if (guest_) guest_->chat(chat_input_);
  chat_input_[0] = 0;
  return true;
}

void App::sync_chat() {
  // 온라인 채팅: 기록은 200줄에서 잘리므로 받은 줄 수로 새 줄을 센다
  const std::vector<ChatLine>* log = host_ ? &host_->chat_log() : guest_ ? &guest_->chat_log() : nullptr;
  const uint64_t total = host_ ? host_->chat_count() : guest_ ? guest_->chat_count() : 0;
  if (total < chat_seen_) chat_seen_ = 0;  // 방을 새로 열었다
  if (log && total > chat_seen_) {
    const size_t n = static_cast<size_t>(std::min<uint64_t>(total - chat_seen_, log->size()));
    for (size_t i = log->size() - n; i < log->size(); ++i) chat_view_.push_back({(*log)[i].name, (*log)[i].text, false});
  }
  chat_seen_ = total;
  // 코어·스크립트 오류(대전 로그의 오류 줄). 새 대전이면 로그가 비워져 다시 센다
  size_t errors = 0;
  for (const auto& l : game_.log(WX_VIEW_ALL)) {
    if (l.kind != LogLine::Error) continue;
    if (++errors <= error_seen_) continue;
    if (!chat_view_.empty() && chat_view_.back().error && chat_view_.back().text == l.text) ++chat_view_.back().count;
    else chat_view_.push_back({wxstr(1308), l.text, true});
  }
  error_seen_ = errors;
  if (chat_view_.size() > 300) chat_view_.erase(chat_view_.begin(), chat_view_.end() - 300);
}

void App::draw_chat_bar(ImVec2 pos, ImVec2 size) {
  sync_chat();
  ImGui::SetNextWindowPos(pos);
  ImGui::SetNextWindowSize(size);
  // 장 배경 그림이 깔렸으면 비치게(글자가 읽히도록 장보다 조금 더 어둡게)
  ImGui::PushStyleColor(ImGuiCol_WindowBg, field_bg_ ? IM_COL32(8, 10, 16, 140) : IM_COL32(12, 14, 22, 255));
  ImGui::Begin(wxstr(1307), nullptr,
               ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize | ImGuiWindowFlags_NoCollapse |
                   ImGuiWindowFlags_NoTitleBar | (portrait() ? 0 : ImGuiWindowFlags_NoBringToFrontOnFocus));
  ImGui::PopStyleColor();
  ImGui::BeginChild("chat_lines", ImVec2(0, ImGui::GetContentRegionAvail().y - ImGui::GetFrameHeightWithSpacing()));
  for (const auto& c : chat_view_) {
    if (c.error) {
      ImGui::PushStyleColor(ImGuiCol_Text, ImVec4(1.0f, 0.45f, 0.45f, 1));
      ImGui::PushTextWrapPos(0.0f);
      if (c.count > 1) ImGui::Text("%s  ×%d", c.text.c_str(), c.count);
      else ImGui::TextUnformatted(c.text.c_str());
      ImGui::PopTextWrapPos();
      ImGui::PopStyleColor();
      continue;
    }
    ImGui::TextColored(ImVec4(0.55f, 0.8f, 1.0f, 1), "%s:", c.name.c_str());
    ImGui::SameLine();
    ImGui::PushTextWrapPos(0.0f);
    ImGui::TextUnformatted(c.text.c_str());
    ImGui::PopTextWrapPos();
  }
  if (ImGui::GetScrollY() >= ImGui::GetScrollMaxY() - 4) ImGui::SetScrollHereY(1.0f);  // 맨 아래를 보고 있으면 따라간다
  ImGui::EndChild();
  chat_input(-1);
  ImGui::End();
}

// 방 규칙: 만들 때 정하고 방 안에서는 바꾸지 않는다(사용자 결정 2026-12-14)
namespace {
const char* const kRoomFormats[] = {"", "diva", "key", "allstar"};
}  // namespace

void App::draw_room_rules() {
  ImGui::SetNextItemWidth(px(220));
  if (ImGui::BeginCombo(wxstr(1614), format_label(kRoomFormats[room_format_]))) {
    for (int i = 0; i < 4; ++i)
      if (row(format_label(kRoomFormats[i]), room_format_ == i)) room_format_ = i;
    ImGui::EndCombo();
  }
  if (!room_mayu_set_) {
    room_mayu_set_ = true;
    if (const wxtest::MayuList* m = wxtest::default_mayu_list()) room_mayu_ = m->id;
  }
  const auto& lists = wxtest::mayu_lists();
  std::string mayu_label = wxstr(1617);
  for (const auto& l : lists)
    if (l.id == room_mayu_) mayu_label = l.name;
  ImGui::SetNextItemWidth(px(220));
  if (ImGui::BeginCombo(wxstr(1616), mayu_label.c_str())) {
    if (row(wxstr(1617), room_mayu_.empty())) room_mayu_.clear();
    for (const auto& l : lists)
      if (row(l.name.c_str(), l.id == room_mayu_)) room_mayu_ = l.id;
    ImGui::EndCombo();
  }
  ImGui::Checkbox(wxstr(1274), &room_check_);
  ImGui::Checkbox(wxstr(1635), &room_time_);
}

void App::draw_host(ImVec2 size) {
  if (host_ && host_->is_open()) {
    draw_room(size);
    return;
  }
  screen_ = Screen::Join;  // 방 만들기는 LAN 배틀의 팝업
}

// LAN 배틀의 「방 만들기」 팝업(열려 있을 때만 부른다). 방을 열면 방 화면으로
void App::draw_host_form() {
  ImGui::SetNextItemWidth(px(220));
  ImGui::InputTextWithHint(wxstr(1305), wxstr(1304), room_name_, sizeof room_name_);
  ImGui::SetNextItemWidth(px(220));
  ImGui::InputTextWithHint(wxstr(1292), wxstr(1303), password_, sizeof password_);
  ImGui::SetNextItemWidth(px(220));
  ImGui::InputInt(wxstr(1293), &port_);
  draw_room_rules();
  if (ImGui::Button(wxstr(1302), ImVec2(px(140), 0))) {
    leave_online();
    host_ = std::make_unique<OnlineHost>(db_, game_);
    online_error_.clear();
    my_deck_cached_ = -1;
    if (!host_->open(static_cast<uint16_t>(port_), nick_, room_name_, password_, online_error_)) {
      host_.reset();
    } else {
      host_->set_avatar(avatar_);  // open이 방 상태를 새로 만들므로 그 뒤에
      host_->set_rules(kRoomFormats[room_format_], room_mayu_, room_check_, room_time_);
      finder_.reset();
      screen_ = Screen::Host;
      ImGui::CloseCurrentPopup();
    }
  }
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1077), ImVec2(px(140), 0))) ImGui::CloseCurrentPopup();
  if (!online_error_.empty()) ImGui::TextColored(kBad, "%s", online_error_.c_str());
}

void App::draw_server(ImVec2 size) {
  if (guest_ && guest_->joined() && (guest_->connected() || guest_->connecting())) {
    draw_room(size);
    return;
  }
  if (!browser_) browser_ = std::make_unique<ServerBrowser>();
  browser_->poll();
  const ServerEntry* srv = server_sel_ >= 0 && server_sel_ < static_cast<int>(servers_.size()) ? &servers_[server_sel_] : nullptr;
  const bool busy = browser_->busy() || (guest_ && guest_->connecting());
  auto refresh = [&] {
    if (srv && !browser_->busy()) browser_->refresh(srv->address, srv->port, online_error_);
  };
  if (server_refresh_) {  // 들어오자마자·서버를 바꾸면 그 서버의 방 목록
    server_refresh_ = false;
    online_error_.clear();
    refresh();
  }
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::SetNextWindowSize(ImVec2(px(680), 0));
  ImGui::Begin(wxstr(1642), nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoMove);
  ImGui::SetNextItemWidth(px(220));
  if (!nick_[0]) std::snprintf(nick_, sizeof nick_, "%s", wxstr(1300));
  ImGui::InputText(wxstr(1299), nick_, sizeof nick_);
  if (ImGui::IsItemDeactivatedAfterEdit()) save_settings();
  // 서버: 설정(configs.json·user_configs.json)의 목록에서 고른다
  if (servers_.empty()) {
    ImGui::PushTextWrapPos(0);
    ImGui::TextDisabled("%s", wxstr(1649));
    ImGui::PopTextWrapPos();
  } else {
    ImGui::SetNextItemWidth(px(320));
    if (ImGui::BeginCombo(wxstr(1642), srv ? srv->name.c_str() : "")) {
      for (int i = 0; i < static_cast<int>(servers_.size()); ++i)
        if (row(servers_[i].name.c_str(), i == server_sel_) && i != server_sel_) {
          server_sel_ = i;
          server_refresh_ = true;
        }
      ImGui::EndCombo();
    }
    ImGui::SameLine();
    ImGui::BeginDisabled(busy);
    if (ImGui::Button(wxstr(1644))) {
      online_error_.clear();
      refresh();
    }
    ImGui::EndDisabled();
  }
  if (!browser_->status.empty()) ImGui::TextDisabled("%s", browser_->status.c_str());
  // 들어가기·만들기: 접속하자마자 방에 들어가 kJoin을 보내고, 덱도 보낸다(IP 참가와 같다)
  auto join = [&](bool spectate, const std::function<void(OnlineGuest&)>& pre) {
    if (!srv) return;
    const ServerEntry to = *srv;
    leave_online();
    guest_ = std::make_unique<OnlineGuest>(db_, game_);
    guest_->set_avatar(avatar_);
    pre(*guest_);
    online_error_.clear();
    via_server_ = true;
    std::string text;
    if (!guest_->connect(to.address, to.port, nick_, password_, spectate, online_error_)) guest_.reset();
    else if (online_deck_ < static_cast<int>(decks_.size()) &&
             wxtest::read_deck_text(wxtest::data_dir() + "/decks/" + decks_[online_deck_] + ".json", text))
      guest_->send_deck(text);
  };
  // 방 목록
  ImGui::BeginChild("server_rooms", ImVec2(0, px(260)), ImGuiChildFlags_Borders);
  if (browser_->rooms().empty()) ImGui::TextDisabled("%s", wxstr(1645));
  for (const auto& r : browser_->rooms()) {
    ImGui::PushID(static_cast<int>(r.id));
    std::string line = (r.locked ? std::string(wxstr(1288)) : "") + r.name + "  " + std::to_string(r.players) + "/2  " + format_label(r.format);
    if (!r.mayu_name.empty()) line += "  " + r.mayu_name;
    if (r.time_limit) line += "  " + std::string(wxstr(1633));
    if (r.in_duel) line += wxstr(1295);
    ImGui::AlignTextToFramePadding();
    ImGui::TextUnformatted(line.c_str());
    if (!portrait()) ImGui::SameLine(ImGui::GetContentRegionMax().x - 150);
    // 잠긴 방은 비밀번호를 묻는다
    const ServerRoomInfo room = r;
    auto enter = [&](bool spectate) {
      if (room.locked) {
        server_pending_ = room.id;
        server_pending_spectate_ = spectate;
        password_[0] = 0;
        ImGui::OpenPopup("##srv_pass");
      } else {
        join(spectate, [&](OnlineGuest& g) { g.enter_server_room(room.id); });
      }
    };
    ImGui::BeginDisabled(busy || r.players >= 2 || r.in_duel);
    if (ImGui::Button(wxstr(1646), ImVec2(px(70), 0))) enter(false);
    ImGui::EndDisabled();
    ImGui::SameLine();
    ImGui::BeginDisabled(busy);
    if (ImGui::Button(wxstr(1647), ImVec2(px(70), 0))) enter(true);
    ImGui::EndDisabled();
    if (ImGui::BeginPopupModal("##srv_pass", nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoTitleBar)) {
      ImGui::SetNextItemWidth(px(220));
      if (ImGui::IsWindowAppearing()) ImGui::SetKeyboardFocusHere();
      ImGui::InputText(wxstr(1292), password_, sizeof password_);
      if (ImGui::Button(wxstr(1646), ImVec2(px(110), 0))) {
        const uint32_t id = server_pending_;
        ImGui::CloseCurrentPopup();
        join(server_pending_spectate_, [id](OnlineGuest& g) { g.enter_server_room(id); });
      }
      ImGui::SameLine();
      if (ImGui::Button(wxstr(1077), ImVec2(px(110), 0))) ImGui::CloseCurrentPopup();
      ImGui::EndPopup();
    }
    ImGui::PopID();
  }
  ImGui::EndChild();
  // 방 만들기: 팝업
  ImGui::BeginDisabled(busy || !srv);
  if (ImGui::Button(wxstr(1306), ImVec2(px(160), 0))) {
    password_[0] = 0;
    ImGui::OpenPopup("##srv_create");
  }
  ImGui::EndDisabled();
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Appearing, ImVec2(0.5f, 0.5f));
  if (ImGui::BeginPopupModal("##srv_create", nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoTitleBar)) {
    ImGui::TextUnformatted(wxstr(1648));
    ImGui::Separator();
    ImGui::SetNextItemWidth(px(220));
    ImGui::InputTextWithHint(wxstr(1305), wxstr(1304), room_name_, sizeof room_name_);
    ImGui::SetNextItemWidth(px(220));
    ImGui::InputTextWithHint(wxstr(1292), wxstr(1303), password_, sizeof password_);
    draw_room_rules();
    if (ImGui::Button(wxstr(1302), ImVec2(px(140), 0))) {
      ImGui::CloseCurrentPopup();
      join(false, [&](OnlineGuest& g) {
        g.create_server_room(room_name_[0] ? room_name_ : std::string(nick_) + wxstr(1348), password_, kRoomFormats[room_format_],
                             room_mayu_, room_check_, room_time_);
      });
    }
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1077), ImVec2(px(140), 0))) ImGui::CloseCurrentPopup();
    ImGui::EndPopup();
  }
  ImGui::SameLine(ImGui::GetWindowWidth() - px(150));
  if (ImGui::Button(wxstr(1086), ImVec2(px(140), 0))) {
    leave_online();
    screen_ = Screen::Menu;
  }
  if (guest_ && !guest_->status.empty()) ImGui::TextDisabled("%s", guest_->status.c_str());
  if (!online_error_.empty()) ImGui::TextColored(kBad, "%s", online_error_.c_str());
  ImGui::End();
}

void App::draw_join(ImVec2 size) {
  if (guest_ && guest_->joined() && (guest_->connected() || guest_->connecting())) {
    draw_room(size);
    return;
  }
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::SetNextWindowSize(ImVec2(px(620), 0));
  ImGui::Begin(wxstr(1650), nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoMove);
  ImGui::SetNextItemWidth(px(220));
  if (!nick_[0]) std::snprintf(nick_, sizeof nick_, "%s", wxstr(1300));
  ImGui::InputText(wxstr(1299), nick_, sizeof nick_);
  if (ImGui::IsItemDeactivatedAfterEdit()) save_settings();  // 설정 「플레이어」의 닉네임과 같다
  // 방 만들기(유프로 LAN 창처럼 여기서): 팝업
  if (!portrait()) ImGui::SameLine(ImGui::GetWindowWidth() - 150);
  if (ImGui::Button(wxstr(1306), ImVec2(px(140), 0))) {
    online_error_.clear();
    ImGui::OpenPopup("##host_form");
  }
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Appearing, ImVec2(0.5f, 0.5f));
  if (ImGui::BeginPopupModal("##host_form", nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoTitleBar)) {
    ImGui::TextUnformatted(wxstr(1306));
    ImGui::Separator();
    draw_host_form();
    ImGui::EndPopup();
  }
  // LAN 방 목록
  ImGui::SeparatorText(wxstr(1298));
  if (!finder_) {
    finder_ = std::make_unique<LanFinder>();
    finder_->search(online_error_);
  }
  if (ImGui::Button(wxstr(1297))) {
    online_error_.clear();
    finder_->search(online_error_);
  }
  ImGui::BeginChild("rooms", ImVec2(0, px(160)), ImGuiChildFlags_Borders);
  ImGui::PushTextWrapPos(0);
  if (finder_->rooms().empty()) ImGui::TextDisabled(wxstr(1296));
  ImGui::PopTextWrapPos();
  for (const auto& r : finder_->rooms()) {
    char label[256];
    std::snprintf(label, sizeof label, "%s%s  (%s)  %d/2%s  %s:%u", r.locked ? wxstr(1288) : "", r.room_name.c_str(), r.host_name.c_str(),
                  r.players, r.in_duel ? wxstr(1295) : "", r.ip.c_str(), r.port);
    if (row(label)) {
      std::snprintf(ip_, sizeof ip_, "%s", r.ip.c_str());
      port_ = r.port;
      join_spectate_ = r.players >= 2 || r.in_duel;
    }
  }
  ImGui::EndChild();
  ImGui::SeparatorText(wxstr(1289));
  ImGui::SetNextItemWidth(px(220));
  ImGui::InputText(wxstr(1294), ip_, sizeof ip_);
  ImGui::SetNextItemWidth(px(220));
  ImGui::InputInt(wxstr(1293), &port_);
  ImGui::SetNextItemWidth(px(220));
  ImGui::InputText(wxstr(1292), password_, sizeof password_);
  ImGui::Checkbox(wxstr(1291), &join_spectate_);
  ImGui::TextUnformatted(wxstr(1099));
  ImGui::SameLine();
  deck_combo("##joindeck", online_deck_);
  const bool busy = guest_ && guest_->connecting();
  ImGui::BeginDisabled(busy);
  if (ImGui::Button(busy ? wxstr(1290) : wxstr(1289), ImVec2(px(140), 0))) {
    if (!guest_) guest_ = std::make_unique<OnlineGuest>(db_, game_);
    online_error_.clear();
    std::string text;
    guest_->set_avatar(avatar_);
    if (guest_->connect(ip_, static_cast<uint16_t>(port_), nick_, password_, join_spectate_, online_error_) &&
        online_deck_ < static_cast<int>(decks_.size()) &&
        wxtest::read_deck_text(wxtest::data_dir() + "/decks/" + decks_[online_deck_] + ".json", text))
      guest_->send_deck(text);
  }
  ImGui::EndDisabled();
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1086), ImVec2(px(140), 0))) {
    leave_online();
    finder_.reset();
    screen_ = Screen::Menu;
  }
  if (guest_ && !guest_->status.empty()) ImGui::TextDisabled("%s", guest_->status.c_str());
  if (!online_error_.empty()) ImGui::TextColored(kBad, "%s", online_error_.c_str());
  ImGui::End();
}

void App::draw_room(ImVec2 size) {
  const bool hosting = host_ && host_->is_open();
  const RoomState& room = hosting ? host_->room() : guest_->room();
  const int my_seat = hosting ? host_->host_seat() : guest_->spectating() ? -1 : guest_->seat();
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::SetNextWindowSize(portrait() ? ImVec2(size.x * 0.98f, size.y - 2 * safe_top_ - 20) : ImVec2(std::min(size.x - 40, 980.0f), std::min(size.y - 40, 640.0f)));
  const std::string title = (room.locked ? wxstr(1288) : "") + room.room_name + "###room";
  ImGui::Begin(title.c_str(), nullptr, ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize);
  ImGui::TextDisabled("%s", (hosting ? host_->status : guest_->status).c_str());
  if (hosting) {
    std::string ips;
    static double asked = -1;  // 이름 조회라 느릴 수 있다: 10초에 한 번만
    static std::vector<std::string> found;
    if (asked < 0 || ImGui::GetTime() - asked > 10) {
      found = local_ipv4();
      asked = ImGui::GetTime();
    }
    for (const auto& ip : found) ips += (ips.empty() ? "" : ", ") + ip;
    ImGui::PushTextWrapPos(0);
    ImGui::TextDisabled(wxstr(1287), ips.empty() ? "?" : ips.c_str(), port_);
    ImGui::PopTextWrapPos();
  }

  ImGui::BeginChild("left", portrait() ? ImVec2(0, ImGui::GetContentRegionAvail().y * 0.62f)
                                       : ImVec2(ImGui::GetContentRegionAvail().x * 0.55f, -ImGui::GetFrameHeightWithSpacing() * 1.4f));
  // 방장 덱(앉아 있을 때만 쓴다)
  if (hosting && my_seat >= 0 && my_deck_cached_ != online_deck_) {
    my_deck_cached_ = online_deck_;
    my_deck_ = wxtest::DeckFile{};
    my_deck_problems_.clear();
    std::string err;
    my_deck_loaded_ = online_deck_ < static_cast<int>(decks_.size()) &&
                      wxtest::load_deck(wxtest::data_dir() + "/decks/" + decks_[online_deck_] + ".json", db_, my_deck_, err);
    if (my_deck_loaded_) {
      const wxtest::DeckCheck c = host_->check(my_deck_);
      my_deck_problems_ = c.problems;
      if (!c.error.empty()) my_deck_problems_.push_back(wxstr(1286) + c.error);
    } else {
      my_deck_problems_.push_back(err);
    }
  }
  const bool i_watch = hosting ? my_seat < 0 : guest_->spectating();
  // P1·P2 자리
  for (int i = 0; i < 2; ++i) {
    ImGui::PushID(i);
    ImGui::SeparatorText(i == 0 ? "P1" : "P2");
    const SeatState& s = room.seat[i];
    const bool mine = my_seat == i;
    if (s.name.empty()) {
      ImGui::TextDisabled(wxstr(1138));
      if (i_watch && !room.in_duel && ImGui::Button(wxstr(1285))) {
        if (hosting) host_->host_to_duelist();
        else guest_->to_duelist();
      }
    } else if (s.host) {
      ImGui::Text(wxstr(1277), s.name.c_str(), mine ? wxstr(1122) : "");
      if (mine) {
        if (!portrait()) ImGui::SameLine();
        deck_combo("##mydeck", online_deck_);
        problems_list(my_deck_problems_);
        if (!room.in_duel && ImGui::Button(wxstr(1279), ImVec2(px(120), 0))) host_->host_to_spectator();
      }
    } else {
      ImGui::Text("%s%s", s.name.c_str(), mine ? wxstr(1122) : "");
      ImGui::SameLine();
      if (s.ready) ImGui::TextColored(kGood, wxstr(1284));
      else ImGui::TextColored(kWarn, wxstr(1283));
      if (hosting && !room.in_duel) {
        ImGui::SameLine();
        if (small_button(wxstr(1276))) host_->kick_seat(i);
      }
      if (mine && !room.in_duel) {
        ImGui::TextUnformatted(wxstr(1099));
        ImGui::SameLine();
        if (deck_combo("##joindeck2", online_deck_)) {
          std::string text;
          if (wxtest::read_deck_text(wxtest::data_dir() + "/decks/" + decks_[online_deck_] + ".json", text)) guest_->send_deck(text);
        }
      }
      if (s.deck_ok || !s.problems.empty()) problems_list(s.problems);
      else ImGui::TextDisabled(wxstr(1282));
      if (mine && !room.in_duel) {
        const bool can_ready = s.deck_ok || (!room.check_decks && !s.problems.empty());
        ImGui::BeginDisabled(!can_ready && !guest_->ready());
        if (ImGui::Button(guest_->ready() ? wxstr(1281) : wxstr(1280), ImVec2(px(120), 0))) guest_->set_ready(!guest_->ready());
        ImGui::EndDisabled();
        ImGui::SameLine();
        if (ImGui::Button(wxstr(1279), ImVec2(px(120), 0))) guest_->to_spectator();
        // 확인용(--join): 덱 검사가 끝나면 바로 준비
        if (dev_auto_start_ && s.deck_ok && !guest_->ready()) {
          guest_->set_ready(true);
          dev_auto_start_ = false;
        }
      }
    }
    ImGui::PopID();
  }
  // 관전자
  const size_t watchers = room.spectators.size() + (room.host_watching && !room.dedicated ? 1 : 0);
  ImGui::SeparatorText((wxstr(1278) + std::to_string(watchers) + wxstr(1143)).c_str());
  if (room.host_watching && !room.dedicated) ImGui::BulletText(wxstr(1277), room.host_name.c_str(), hosting ? wxstr(1122) : "");
  for (size_t i = 0; i < room.spectators.size(); ++i) {
    ImGui::BulletText("%s", room.spectators[i].c_str());
    if (hosting) {
      ImGui::SameLine();
      ImGui::PushID(static_cast<int>(i));
      if (small_button(wxstr(1276))) host_->kick_spectator(i);
      ImGui::PopID();
    }
  }
  // 방 설정
  ImGui::SeparatorText(wxstr(1275));
  ImGui::TextDisabled(wxstr(1619), format_label(room.format), room.mayu_id.empty() ? wxstr(1617) : room.mayu_name.c_str());
  ImGui::TextDisabled(wxstr(1273), room.check_decks ? wxstr(1272) : wxstr(1271));
  ImGui::TextDisabled(wxstr(1636), room.time_limit ? wxstr(1272) : wxstr(1271));
  ImGui::EndChild();

  if (!portrait()) ImGui::SameLine();
  ImGui::BeginChild("right", ImVec2(0, -ImGui::GetFrameHeightWithSpacing() * 1.4f - (portrait() ? ImGui::GetTextLineHeightWithSpacing() : 0)));
  ImGui::SeparatorText(wxstr(1270));
  draw_chat(ImGui::GetContentRegionAvail().y - ImGui::GetFrameHeightWithSpacing() - 4);
  ImGui::EndChild();

  // 아래 버튼. 폰은 안내 문장을 버튼 위 줄에
  const char* waiting = hosting ? (host_->can_start() ? "" : room.seat[0].name.empty() || room.seat[1].name.empty() ? wxstr(1268) : wxstr(1267))
                                : room.in_duel ? wxstr(1265) : room.dedicated ? wxstr(1641) : wxstr(1264);
  if (portrait()) ImGui::TextDisabled("%s", waiting);
  if (hosting) {
    const bool my_ok = my_seat < 0 || (my_deck_loaded_ && (!room.check_decks || my_deck_problems_.empty()));
    const bool ready = host_->can_start() && my_ok;
    ImGui::BeginDisabled(!ready);
    if (ImGui::Button(wxstr(1269), ImVec2(px(160), 0)) || (dev_auto_start_ && ready)) {
      dev_auto_start_ = false;
      std::random_device rd;
      const uint64_t seed = (static_cast<uint64_t>(rd()) << 32) | rd();
      online_error_.clear();
      if (host_->start(my_deck_, seed, online_error_)) {
        viewer_ = std::max(my_seat, 0);  // 방장 자리(관전이면 P1 쪽에서 본다)
        pass_to_ = -1;
        picks_.clear();
        open_zone_ = -1;
        open_host_ = 0;
      }
    }
    ImGui::EndDisabled();
    if (*waiting && !portrait()) {
      ImGui::SameLine();
      ImGui::TextDisabled("%s", waiting);
    }
    ImGui::SameLine(ImGui::GetWindowWidth() - px(170));
    if (ImGui::Button(wxstr(1266), ImVec2(px(160), 0))) {
      leave_online();
      screen_ = Screen::Join;
    }
  } else {
    if (!portrait()) ImGui::TextDisabled("%s", waiting);
    else ImGui::Dummy(ImVec2(0, 0));
    ImGui::SameLine(ImGui::GetWindowWidth() - px(170));
    if (ImGui::Button(wxstr(1171), ImVec2(px(160), 0))) {
      const bool from_server = via_server_;
      leave_online();
      screen_ = from_server ? Screen::Server : Screen::Join;
    }
  }
  if (!online_error_.empty()) ImGui::TextColored(kBad, "%s", online_error_.c_str());
  ImGui::End();
}

}  // namespace wxframe
