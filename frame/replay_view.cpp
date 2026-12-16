// 리플레이 화면: 저장된 리플레이 목록, 재생 조작(다음 한 수·자동 재생·처음부터·시점)
#include <algorithm>
#include <filesystem>

#include "imgui.h"
#include "replay.h"
#include "view.h"

#include "strings.h"
namespace wxframe {

void App::reload_replay_list() {
  replays_.clear();
  std::error_code ec;
  for (const auto& e : std::filesystem::directory_iterator(wxtest::replay_dir(), ec))
    if (e.is_regular_file() && e.path().extension() == ".json") replays_.push_back(e.path().filename().string());
  std::sort(replays_.rbegin(), replays_.rend());  // 파일 이름이 날짜로 시작한다: 최근 것부터
  replay_sel_ = replays_.empty() ? -1 : 0;
  replay_error_.clear();
}

void App::draw_replay_list(ImVec2 size) {
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::SetNextWindowSize(portrait() ? ImVec2(size.x * 0.97f, size.y * 0.8f) : ImVec2(std::min(760.0f, size.x - 40), std::min(560.0f, size.y - 40)), ImGuiCond_Always);
  ImGui::Begin(wxstr(1369), nullptr, ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoResize);
  ImGui::PushTextWrapPos(0);
  ImGui::TextDisabled(wxstr(1368));
  ImGui::PopTextWrapPos();
  const float list_h = ImGui::GetContentRegionAvail().y - ImGui::GetFrameHeightWithSpacing() * 2;
  if (ImGui::BeginChild(wxstr(1367), ImVec2(0, list_h), ImGuiChildFlags_Borders)) {
    for (int i = 0; i < static_cast<int>(replays_.size()); ++i)
      if (row(replays_[i].c_str(), i == replay_sel_, ImGuiSelectableFlags_AllowDoubleClick)) {
        replay_sel_ = i;
        if (ImGui::IsMouseDoubleClicked(ImGuiMouseButton_Left)) open_replay(replays_[i]);
      }
    if (replays_.empty()) ImGui::TextDisabled(wxstr(1366));
  }
  ImGui::EndChild();
  if (ImGui::Button(wxstr(1365)) && replay_sel_ >= 0 && replay_sel_ < static_cast<int>(replays_.size())) open_replay(replays_[replay_sel_]);
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1364))) reload_replay_list();
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1086))) screen_ = Screen::Menu;
  if (!replay_error_.empty()) ImGui::TextColored(ImVec4(1, 0.4f, 0.4f, 1), "%s", replay_error_.c_str());
  ImGui::End();
}

void App::open_replay(const std::string& file) {
  wxtest::Replay r;
  replay_error_.clear();
  const bool path = file.find_first_of("/\\") != std::string::npos;
  if (!wxtest::load_replay(path ? file : wxtest::replay_dir() + "/" + file, r, replay_error_)) return;
  ai_stop();
  if (!game_.start_replay(r, replay_error_)) return;
  screen_ = Screen::Replay;  // 다 보고 나가면 목록으로
  viewer_ = 0;
  replay_auto_ = false;
  replay_last_ = 0;
  picks_.clear();
  open_zone_ = -1;
  open_host_ = 0;
}

void App::replay_tick() {
  if (!replay_auto_ || game_.playing()) return;
  const double now = ImGui::GetTime();
  if (now - replay_last_ < replay_delay_) return;
  replay_last_ = now;
  if (!game_.replay_step()) replay_auto_ = false;
}

void App::draw_replay_controls(ImVec2 pos) {
  ImGui::SetNextWindowPos(pos, ImGuiCond_Always, ImVec2(0.5f, 0.0f));
  ImGui::Begin(wxstr(1363), nullptr,
               ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoSavedSettings |
                   (portrait() ? ImGuiWindowFlags_NoTitleBar : 0));
  const wxtest::Replay& r = game_.replay();
  if (portrait()) ImGui::AlignTextToFramePadding();
  else ImGui::Text("%s  %s vs %s", r.date.c_str(), r.side[0].deck.c_str(), r.side[1].deck.c_str());
  ImGui::Text("%zu / %zu", game_.replay_pos(), game_.replay_size());
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1362))) {
    const wxtest::Replay copy = r;
    std::string err;
    if (!game_.start_replay(copy, err)) replay_error_ = err;
    replay_auto_ = false;
  }
  ImGui::SameLine();
  ImGui::BeginDisabled(replay_auto_ || game_.replay_pos() >= game_.replay_size());
  if (ImGui::Button(wxstr(1361))) {
    game_.flush();
    game_.replay_step();
  }
  ImGui::EndDisabled();
  ImGui::SameLine();
  if (ImGui::Button(replay_auto_ ? wxstr(1360) : wxstr(1359))) replay_auto_ = !replay_auto_;
  if (!portrait()) ImGui::SameLine();
  ImGui::SetNextItemWidth(ImGui::GetFontSize() * 6);
  ImGui::SliderFloat(wxstr(1358), &replay_delay_, 0.0f, 2.0f, "%.1f");
  flow(wxstr(1357));
  if (ImGui::Button(viewer_ == 0 ? wxstr(1357) : wxstr(1356))) {
    viewer_ = 1 - viewer_;
    open_zone_ = -1;
  }
  if (game_.replay_pos() >= game_.replay_size())
    ImGui::TextDisabled(r.winner >= 0 ? wxstr(1355) : wxstr(1354), r.winner + 1);
  ImGui::End();
}

}  // namespace wxframe
