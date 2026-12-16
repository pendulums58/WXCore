// 메뉴의 저장소 칸(받기 상태·토큰·다시 받기)과 비공개 저장소 토큰 입력 창
#include <imgui.h>

#include <algorithm>

#include "auth.h"
#include "view.h"

#include "strings.h"
namespace wxframe {

void App::open_auth(const std::string& key, const std::string& name, const std::string& message, bool manual) {
  auth_.key = key;
  auth_.name = name;
  auth_.message = message;
  auth_.manual = manual;
  auth_.open = true;
  auth_.token[0] = '\0';
}

void App::apply_token(const std::string& key, const std::string& token) {
  // 토큰을 기다리던 저장소만 다시 받는다(이미 받은 공개 저장소는 그대로)
  const auto status = repos_.status();
  for (size_t i = 0; i < repo_cfgs_.size(); ++i)
    if (auth_key(repo_cfgs_[i].url) == key) {
      repo_cfgs_[i].token = token;
      if (i < status.size() && (status[i].state == RepoStatus::NeedsAuth || status[i].state == RepoStatus::Failed))
        repo_queue_.push_back({static_cast<int>(i), false});
    }
  pics_.set_token(key, token);
}

void App::draw_repo_section() {
  const auto status = repos_.status();
  bool needs_auth = false;
  for (const auto& s : status) needs_auth |= s.state == RepoStatus::NeedsAuth;
  if (!ImGui::CollapsingHeader(wxstr(1406), repos_.running() || needs_auth ? ImGuiTreeNodeFlags_DefaultOpen : 0)) return;
  const bool busy = repos_.running() || !repo_queue_.empty();
  if (portrait()) ImGui::PushTextWrapPos(ImGui::GetIO().DisplaySize.x * 0.86f);
  for (size_t i = 0; i < status.size(); ++i) {
    const auto& s = status[i];
    ImGui::PushID(static_cast<int>(i));
    const ImVec4 col = s.state == RepoStatus::Failed      ? ImVec4(1, 0.5f, 0.4f, 1)
                       : s.state == RepoStatus::NeedsAuth ? ImVec4(1, 0.8f, 0.3f, 1)
                       : s.state == RepoStatus::Done      ? ImVec4(0.5f, 0.9f, 0.5f, 1)
                                                          : ImVec4(0.8f, 0.8f, 0.8f, 1);
    if (s.state == RepoStatus::Working)
      ImGui::TextColored(col, "%s: %s %d%%", s.name.c_str(), s.message.c_str(), s.percent);
    else
      ImGui::TextColored(col, "%s: %s", s.name.c_str(), s.message.c_str());
    if (i < repo_cfgs_.size()) {
      const std::string key = auth_key(repo_cfgs_[i].url);
      flow(wxstr(1401));
      if (small_button(wxstr(1401))) open_auth(key, s.name, s.message, true);
      ImGui::BeginDisabled(busy);
      flow(wxstr(1405));
      if (small_button(wxstr(1405))) repo_queue_.push_back({static_cast<int>(i), false});
      flow(wxstr(1399));
      if (small_button(wxstr(1399))) fresh_confirm_ = static_cast<int>(i);
      ImGui::EndDisabled();
    }
    ImGui::PopID();
  }
  if (status.empty()) ImGui::TextDisabled(wxstr(1404));
  // 카드 그림 받기
  const auto pics = pics_.states();
  for (size_t i = 0; i < pics.size(); ++i) {
    const auto& p = pics[i];
    ImGui::PushID(1000 + static_cast<int>(i));
    const ImVec4 col = p.needs_auth ? ImVec4(1, 0.8f, 0.3f, 1) : ImVec4(0.8f, 0.8f, 0.8f, 1);
    ImGui::TextColored(col, wxstr(1403), p.name.c_str(), p.saved, p.missing, p.skipped ? wxstr(1402) : "",
                       p.message.empty() ? "" : " - ", p.message.c_str());
    flow(wxstr(1401));
    if (small_button(wxstr(1401))) open_auth(p.key, p.name, p.message, true);
    flow(wxstr(1400));
    if (small_button(wxstr(1400))) {
      auth_dismissed_.erase(p.key);
      pics_.retry();
      tex_.reload();
    }
    ImGui::PopID();
  }
  if (portrait()) ImGui::PopTextWrapPos();
  if (fresh_confirm_ >= 0) ImGui::OpenPopup(wxstr(1399));
  if (ImGui::BeginPopupModal(wxstr(1399), nullptr, ImGuiWindowFlags_AlwaysAutoResize)) {
    const int i = fresh_confirm_;
    ImGui::Text(wxstr(1398), i >= 0 && i < static_cast<int>(repo_cfgs_.size()) ? repo_cfgs_[i].name.c_str() : "");
    ImGui::TextDisabled(wxstr(1397));
    if (ImGui::Button(wxstr(1396)) && i >= 0) {
      repo_queue_.push_back({i, true});
      fresh_confirm_ = -1;
      ImGui::CloseCurrentPopup();
    }
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1077))) {
      fresh_confirm_ = -1;
      ImGui::CloseCurrentPopup();
    }
    ImGui::EndPopup();
  }
}

void App::draw_auth_popup() {
  // 토큰이 필요한 저장소·그림 출처를 하나씩 묻는다(건너뛴 것·다시 묻지 않기는 빼고)
  if (!auth_.open) {
    auto want = [&](const std::string& key) { return !key.empty() && !auth_skip_.count(key) && !auth_dismissed_.count(key); };
    const auto status = repos_.status();
    for (size_t i = 0; i < status.size() && i < repo_cfgs_.size() && !auth_.open; ++i)
      if (status[i].state == RepoStatus::NeedsAuth && want(auth_key(repo_cfgs_[i].url)))
        open_auth(auth_key(repo_cfgs_[i].url), status[i].name, status[i].message, false);
    for (const auto& a : pics_.auth_needed())
      if (!auth_.open && want(a.key)) open_auth(a.key, a.name, a.message, false);
    if (!auth_.open) return;
  }
  if (!ImGui::IsPopupOpen(wxstr(1395))) ImGui::OpenPopup(wxstr(1395));
  if (portrait())  // 화면 키보드에 버튼이 가리지 않게 위쪽에
    ImGui::SetNextWindowPos(ImVec2(ImGui::GetIO().DisplaySize.x / 2, safe_top_ + px(10)), ImGuiCond_Always, ImVec2(0.5f, 0));
  if (!ImGui::BeginPopupModal(wxstr(1395), nullptr, ImGuiWindowFlags_AlwaysAutoResize)) return;
  auto close = [&] {
    auth_.open = false;
    auth_.token[0] = '\0';
    ImGui::CloseCurrentPopup();
  };
  ImGui::Text("%s", auth_.name.c_str());
  ImGui::TextDisabled("%s", auth_.key.c_str());
  if (!auth_.message.empty()) ImGui::TextColored(ImVec4(1, 0.8f, 0.3f, 1), "%s", auth_.message.c_str());
  ImGui::PushTextWrapPos(std::min(ImGui::GetFontSize() * 60, ImGui::GetIO().DisplaySize.x * 0.94f));  // 세로 화면에서 잘리지 않게
  ImGui::TextUnformatted(wxstr(1394));
#ifdef _WIN32
  ImGui::TextDisabled(wxstr(1393));  // Windows 자격 증명 관리자
#endif
  ImGui::PopTextWrapPos();
  ImGui::SetNextItemWidth(portrait() ? px(250) : ImGui::GetFontSize() * 28);
  if (ImGui::IsWindowAppearing()) ImGui::SetKeyboardFocusHere();
  const bool enter = ImGui::InputText("##token", auth_.token, sizeof auth_.token,
                                      ImGuiInputTextFlags_Password | ImGuiInputTextFlags_EnterReturnsTrue);
  // 폰에는 Ctrl+V가 없다. 클립보드의 앞뒤 공백·줄바꿈은 뗀다
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1651))) {
    std::string clip = ImGui::GetClipboardText() ? ImGui::GetClipboardText() : "";
    const size_t from = clip.find_first_not_of(" \t\r\n"), to = clip.find_last_not_of(" \t\r\n");
    clip = from == std::string::npos ? "" : clip.substr(from, to - from + 1);
    std::snprintf(auth_.token, sizeof auth_.token, "%s", clip.c_str());
  }
  const std::string token = auth_.token;
  const std::string owner = auth_owner(auth_.key);
  if (!owner.empty()) {
    const std::string label = wxstr(1392) + owner + wxstr(1391);
    ImGui::Checkbox(label.c_str(), &auth_.same_owner);
  }
  ImGui::BeginDisabled(token.empty());
  if (ImGui::Button(wxstr(1390)) || (enter && !token.empty())) {
    std::string previous;  // 이 저장소의 예전 토큰(같이 넣었던 저장소를 찾는다)
    token_get(auth_.key, previous);
    if (token_set(auth_.key, token)) {
      // 이 저장소 + (체크했으면) 같은 주인의 저장소·그림 출처 중 토큰이 없거나, 예전 토큰이 같았거나, 지금 거절된 것
      std::set<std::string> keys{auth_.key};
      if (!owner.empty() && auth_.same_owner) {
        std::set<std::string> failing;
        const auto status = repos_.status();
        for (size_t i = 0; i < status.size() && i < repo_cfgs_.size(); ++i)
          if (status[i].state == RepoStatus::NeedsAuth) failing.insert(auth_key(repo_cfgs_[i].url));
        for (const auto& a : pics_.auth_needed()) failing.insert(a.key);
        std::vector<std::string> all;
        for (const auto& r : repo_cfgs_) all.push_back(auth_key(r.url));
        for (const auto& p : pics_.states()) all.push_back(p.key);
        for (const auto& k : all) {
          if (auth_owner(k) != owner || keys.count(k)) continue;
          std::string old;
          const bool replace = !token_get(k, old) || (!previous.empty() && old == previous) || failing.count(k);
          if (replace && token_set(k, token)) keys.insert(k);
        }
      }
      for (const auto& k : keys) {
        auth_skip_.erase(k);
        auth_dismissed_.erase(k);
        apply_token(k, token);
      }
      save_auth_skip(auth_skip_path(), auth_skip_);
      close();
    } else {
      auth_.message = wxstr(1389);
    }
  }
  ImGui::EndDisabled();
  flow(auth_.manual ? wxstr(1388) : wxstr(1387));
  if (ImGui::Button(auth_.manual ? wxstr(1388) : wxstr(1387))) {
    if (!auth_.manual) {
      auth_dismissed_.insert(auth_.key);
      pics_.skip(auth_.key);
    }
    close();
  }
  if (!auth_.manual) {
    flow(wxstr(1386));
    if (ImGui::Button(wxstr(1386))) {
      auth_skip_.insert(auth_.key);
      save_auth_skip(auth_skip_path(), auth_skip_);
      pics_.skip(auth_.key);
      close();
    }
  } else if (std::string old; token_get(auth_.key, old)) {
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1385))) {
      token_erase(auth_.key);
      for (auto& r : repo_cfgs_)
        if (auth_key(r.url) == auth_.key) r.token.clear();
      pics_.set_token(auth_.key, "");
      close();
    }
  }
  ImGui::EndPopup();
}

}  // namespace wxframe
