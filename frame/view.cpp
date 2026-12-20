// 화면. 한 PC에서 두 사람이 번갈아 하는 핫시트. 요청을 받은 플레이어의 시점으로 그린다.
#include "view.h"

#include "strings.h"
#include "auth.h"

#include "core_loader.h"
#include "theme.h"

#include <SDL3/SDL.h>
#include <imgui.h>

#include <algorithm>
#include <cmath>
#include <cfloat>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <random>
#include <sstream>

#include "json.h"

namespace wxframe {

namespace {


std::string state_text(const wx_card_info& c) {
  std::string s;
  if (c.flags & 1) s += wxstr(1571);
  if (c.flags & 2) s += wxstr(1570);
  if (c.flags & 16) s += wxstr(1569);
  if (c.keywords & WX_KW_LANCER) s += wxstr(1568);
  if (c.keywords & WX_KW_S_LANCER) s += wxstr(1567);
  if (c.keywords & WX_KW_TRIPLE_CRUSH) s += wxstr(1566);
  if (c.keywords & WX_KW_DOUBLE_CRUSH) s += wxstr(1565);
  if (c.keywords & WX_KW_ASSASSIN) s += wxstr(1564);
  if (c.keywords & WX_KW_SHOOT) s += wxstr(1563);
  if (c.keywords & WX_KW_CANNOT_ATTACK) s += wxstr(1562);
  if (c.n_attached) s += wxstr(1561) + std::to_string(c.n_attached) + "]";
  if (c.n_under) s += wxstr(1560) + std::to_string(c.n_under) + "]";
  return s;
}

}  // namespace

App::App(Textures& tex) : tex_(tex), game_(db_) {
  load_settings();  // 표시 언어를 DB·아이콘보다 먼저
  db_.set_language(lang_);
  db_.open_all();  // 최상단·repositories/*·expansions/의 *.db(뒤가 우선)
  icons_.load(wxtest::data_dirs(), db_.language());
  reload_deck_list();
  if (decks_.size() > 1) deck_[1] = 1;
  game_.set_animate(move_anim_);
}

namespace {
// 설정에서 고르는 그림 자리(textures/<자리>/)
// card: 카드 비율(63:88) 그림, 아니면 화면을 덮는 16:9 그림. size: 권장 크기(설정 창에 보인다)
const struct {
  const char* slot;
  const char* label;
  bool card;
  const char* size;
} kSkins[] = {{"cover", wxstr(1559), true, "630×880 (63:88)"},
              {"cover_lrig", wxstr(1558), true, "630×880 (63:88)"},
              {"bg", wxstr(1557), false, wxstr(1556)},
              {"menu_bg", wxstr(1555), false, wxstr(1554)},
              {"deck_bg", wxstr(1553), false, wxstr(1552)}};

std::string settings_path() { return wxtest::data_dir() + "/config/settings.json"; }

// 데이터 폴더의 <folder>를 탐색기로 연다(없으면 만든다)
void open_folder(const std::string& folder) {
  const std::filesystem::path dir = std::filesystem::path(wxtest::data_dir()) / folder;
  std::error_code ec;
  std::filesystem::create_directories(dir, ec);
  const std::u8string url = u8"file:///" + std::filesystem::absolute(dir, ec).generic_u8string();
  SDL_OpenURL(reinterpret_cast<const char*>(url.c_str()));
}

std::string json_escape(const std::string& s) {
  std::string out;
  for (char c : s) {
    if (c == '"' || c == '\\') out += '\\';
    if (static_cast<unsigned char>(c) >= 0x20) out += c;
  }
  return out;
}
}  // namespace

void App::load_settings() {
  std::ifstream f(settings_path(), std::ios::binary);
  if (!f) return;
  std::stringstream ss;
  ss << f.rdbuf();
  wxtest::Json j;
  if (!wxtest::parse_json(ss.str(), j) || !j.obj()) return;
  if (const wxtest::Json* t = j.get("textures"))
    for (const auto& k : kSkins)
      if (const wxtest::Json* v = t->get(k.slot); v && v->str()) tex_.set_skin(k.slot, *v->str());
  if (const wxtest::Json* v = j.get("move_anim"); v && v->boolean()) move_anim_ = *v->boolean();
  if (const wxtest::Json* v = j.get("show_cid"); v && v->boolean()) show_cid_ = *v->boolean();
  if (const wxtest::Json* v = j.get("portrait_camera"); v && v->boolean()) camera_ = *v->boolean();
  if (const wxtest::Json* v = j.get("move_speed"); v && v->num()) move_speed_ = std::clamp(static_cast<int>(*v->num()), 25, 400);
  if (const wxtest::Json* v = j.get("sfx_volume"); v && v->num()) sounds_.sfx_volume = std::clamp(static_cast<int>(*v->num()), 0, 100);
  if (const wxtest::Json* v = j.get("bgm_volume"); v && v->num()) sounds_.bgm_volume = std::clamp(static_cast<int>(*v->num()), 0, 100);
  if (const wxtest::Json* v = j.get("bgm_on"); v && v->boolean()) sounds_.bgm_on = *v->boolean();
  if (const wxtest::Json* v = j.get("sfx_stack"); v && v->boolean()) sounds_.stack = *v->boolean();
  if (const wxtest::Json* t = j.get("bgm_pick"))
    for (const char* k : Sounds::kBgmFolders)
      if (const wxtest::Json* v = t->get(k); v && v->str()) sounds_.bgm_pick[k] = *v->str();
  if (const wxtest::Json* v = j.get("nickname"); v && v->str()) std::snprintf(nick_, sizeof nick_, "%s", v->str()->c_str());
  if (const wxtest::Json* v = j.get("avatar"); v && v->str()) avatar_ = *v->str();
  if (const wxtest::Json* v = j.get("sd"); v && v->str()) sd_ = *v->str();
  if (const wxtest::Json* v = j.get("theme_color"); v && v->num()) theme::set_accent(static_cast<int>(*v->num()));
  if (const wxtest::Json* v = j.get("language"); v && v->str()) lang_ = *v->str() == "ja" || *v->str() == "en" ? *v->str() : "ko";
}

void App::save_settings() {
  std::error_code ec;
  std::filesystem::create_directories(wxtest::data_dir() + "/config", ec);
  std::ofstream f(settings_path(), std::ios::binary | std::ios::trunc);
  if (!f) return;
  f << "{\n  \"textures\": {";
  bool first = true;
  for (const auto& k : kSkins) {
    f << (first ? "" : ",") << "\n    \"" << k.slot << "\": \"" << json_escape(tex_.skin_choice(k.slot)) << "\"";
    first = false;
  }
  f << "\n  },\n  \"move_anim\": " << (move_anim_ ? "true" : "false") << ",\n  \"move_speed\": " << move_speed_;
  f << ",\n  \"show_cid\": " << (show_cid_ ? "true" : "false");
  f << ",\n  \"portrait_camera\": " << (camera_ ? "true" : "false");
  f << ",\n  \"sfx_volume\": " << sounds_.sfx_volume << ",\n  \"bgm_volume\": " << sounds_.bgm_volume
    << ",\n  \"bgm_on\": " << (sounds_.bgm_on ? "true" : "false") << ",\n  \"sfx_stack\": " << (sounds_.stack ? "true" : "false")
    << ",\n  \"bgm_pick\": {";
  first = true;
  for (const char* k : Sounds::kBgmFolders) {
    f << (first ? "" : ",") << "\n    \"" << k << "\": \"" << json_escape(sounds_.bgm_pick[k]) << "\"";
    first = false;
  }
  f << "\n  },\n  \"nickname\": \"" << json_escape(nick_)
    << "\",\n  \"avatar\": \"" << json_escape(avatar_) << "\",\n  \"sd\": \"" << json_escape(sd_)
    << "\",\n  \"theme_color\": " << theme::accent() << ",\n  \"language\": \"" << lang_ << "\"\n}\n";
}

// 설정 탭 「화면」(그림 자리 고르기·이동 연출)과 「소리」. 바꾸면 바로 저장한다.
// 자리마다 미리보기 타일을 늘어놓는다: 「기본」(textures/<자리>.jpg, 없으면 프레임이 그리는 모양) + textures/<자리>/의 그림
void App::draw_display_settings() {
  bool changed = false;
  if (!ImGui::BeginTabBar("display")) return;
  if (ImGui::BeginTabItem(wxstr(1300))) {
    changed |= draw_player_settings();
    ImGui::EndTabItem();
  }
  if (ImGui::BeginTabItem(wxstr(1434))) {
    const float spacing = ImGui::GetStyle().ItemSpacing.x;
    // 테마 색: 카드 6색(백·적·청·녹·흑·무)의 프레임 색
    ImGui::SeparatorText(wxstr(1587));
    {
      const float u = theme::unit(), d = 26 * u;
      ImDrawList* dl = ImGui::GetWindowDrawList();
      static const int kName[theme::kColors] = {1605, 1602, 1600, 1601, 1603, 1604};
      for (int o = 0; o < theme::kColors; ++o) {
        const int i = theme::kOrder[o];
        if (o) ImGui::SameLine();
        ImGui::PushID(i);
        if (ImGui::InvisibleButton("theme", ImVec2(d, d)) && i != theme::accent()) {
          theme::set_accent(i);
          changed = true;
        }
        const ImVec2 a = ImGui::GetItemRectMin(), c(a.x + d / 2, a.y + d / 2);
        dl->AddCircleFilled(c, d / 2 - 3 * u, theme::swatch(i), 24);
        if (i == theme::accent()) dl->AddCircle(c, d / 2 - 0.5f * u, IM_COL32_WHITE, 24, 2 * u);
        else if (ImGui::IsItemHovered()) dl->AddCircle(c, d / 2 - 0.5f * u, IM_COL32(200, 200, 210, 160), 24, 1.5f * u);
        if (ImGui::IsItemHovered()) ImGui::SetTooltip("%s", wxstr(kName[i]));
        ImGui::PopID();
      }
    }
    // 표시 언어: 카드 텍스트(언어별 DB)·클래스 이름·아이콘 그림. DB를 다시 읽어야 해서 다시 켜야 바뀐다
    {
      static const char* const kLang[] = {"ko", "ja", "en"};
      static const int kLangName[] = {1610, 1611, 1736};
      const int cur = lang_ == "ja" ? 1 : lang_ == "en" ? 2 : 0;
      ImGui::SetNextItemWidth(160 * theme::unit());
      if (ImGui::BeginCombo(wxstr(1609), wxstr(kLangName[cur]))) {
        for (int i = 0; i < 3; ++i)
          if (row(wxstr(kLangName[i]), i == cur) && i != cur) {
            lang_ = kLang[i];
            changed = true;
          }
        ImGui::EndCombo();
      }
      if (lang_ != wxstr_language()) {
        ImGui::SameLine();
        ImGui::TextDisabled("%s", wxstr(1612));
      }
    }
    // 카드 코드번호(cid): 켜면 카드 정보 이름 뒤·덱 에디터 검색 결과에 보인다(오리카·스크립트 작업용)
    changed |= ImGui::Checkbox(wxstr(1588), &show_cid_);
    changed |= ImGui::Checkbox(wxstr(1683), &camera_);
    if (ImGui::IsItemHovered()) ImGui::SetTooltip("%s", wxstr(1682));
    // 화면 그림: 지금 고른 것만 한 줄로(이름 아래). 누르면 그 자리의 그림을 고르는 창
    ImDrawList* dl = ImGui::GetWindowDrawList();
    auto tile = [&](ImDrawList* d, const auto& k, const std::string& file, ImVec2 a, ImVec2 ts) {
      const ImVec2 b(a.x + ts.x, a.y + ts.y);
      const Texture& t = file.empty() ? tex_.file(k.slot) : tex_.path(wxtest::data_dir() + "/textures/" + k.slot + "/" + file);
      if (t.id) {
        // 장에서처럼: 카드는 늘려 붙이고, 배경은 타일을 덮도록 가운데를 잘라 붙인다
        ImVec2 uv0(0, 0), uv1(1, 1);
        if (!k.card) {
          const float sx = ts.x / t.w, sy = ts.y / t.h, sc = std::max(sx, sy);
          uv0 = ImVec2((1 - sx / sc) / 2, (1 - sy / sc) / 2);
          uv1 = ImVec2(1 - uv0.x, 1 - uv0.y);
        }
        d->AddImage(t.id, a, b, uv0, uv1);
      } else if (file.empty()) {
        // 그림이 없는 기본: 프레임이 직접 그리는 모양
        const bool lrig = std::string(k.slot) == "cover_lrig";
        d->AddRectFilled(a, b, k.card ? (lrig ? IM_COL32(70, 30, 80, 255) : IM_COL32(22, 30, 64, 255)) : IM_COL32(16, 19, 28, 255), 4.0f);
        if (k.card)
          d->AddCircle(ImVec2((a.x + b.x) / 2, (a.y + b.y) / 2), ts.x * 0.22f, lrig ? IM_COL32(200, 140, 220, 200) : IM_COL32(130, 160, 230, 200), 0,
                        2.0f);
      } else {
        d->AddRectFilled(a, b, IM_COL32(60, 30, 30, 255), 4.0f);  // 못 읽은 그림
        d->AddText(ImVec2(a.x + 4, a.y + 4), IM_COL32(255, 150, 150, 255), "?");
      }
      if (file.empty()) {
        const ImVec2 lp(a.x + 4, b.y - ImGui::GetFontSize() - 4);
        d->AddRectFilled(ImVec2(lp.x - 2, lp.y - 1), ImVec2(lp.x + ImGui::CalcTextSize(wxstr(1537)).x + 2, lp.y + ImGui::GetFontSize() + 1),
                          IM_COL32(0, 0, 0, 170), 3.0f);
        d->AddText(lp, IM_COL32(230, 230, 240, 255), wxstr(1537));
      }
      return t.id != 0;
    };
    ImGui::Spacing();
    const float right = ImGui::GetCursorScreenPos().x + ImGui::GetContentRegionAvail().x;
    for (size_t si = 0; si < std::size(kSkins); ++si) {
      const auto& k = kSkins[si];
      const ImVec2 ts = k.card ? ImVec2(px(56), px(56) * 88.0f / 63.0f) : ImVec2(px(124), px(78));
      const float w = std::max(ts.x, ImGui::CalcTextSize(k.label).x);
      if (si > 0 && ImGui::GetItemRectMax().x + spacing + w <= right) ImGui::SameLine();
      ImGui::BeginGroup();
      ImGui::TextUnformatted(k.label);
      const ImVec2 a = ImGui::GetCursorScreenPos();
      ImGui::PushID(k.slot);
      const bool clicked = ImGui::InvisibleButton("cur", ts);
      const bool hovered = ImGui::IsItemHovered();
      ImGui::PopID();
      if (clicked) {
        skin_pick_ = static_cast<int>(si);
        ImGui::OpenPopup("skin_pick");  // BeginPopup과 같은 ID 줄에서
      }
      tile(dl, k, tex_.skin_choice(k.slot), a, ts);
      dl->AddRect(ImVec2(a.x - 1, a.y - 1), ImVec2(a.x + ts.x + 1, a.y + ts.y + 1), hovered ? IM_COL32(255, 160, 40, 255) : IM_COL32(200, 210, 230, 90),
                  4.0f, 0, hovered ? 2.0f : 1.0f);
      if (hovered) ImGui::SetTooltip("%s", wxstr(1606));
      ImGui::EndGroup();
    }
    // 고르는 창: 그 자리의 기본 + textures/<자리>/의 그림
    if (ImGui::BeginPopup("skin_pick")) {
      if (skin_pick_ >= 0 && skin_pick_ < static_cast<int>(std::size(kSkins))) {
        const auto& k = kSkins[skin_pick_];
        ImGui::SeparatorText(k.label);
        ImGui::TextDisabled(wxstr(1551), k.slot, k.size);
        const ImVec2 ts = k.card ? ImVec2(px(72), px(72) * 88.0f / 63.0f) : ImVec2(px(160), px(90));
        const std::string cur = tex_.skin_choice(k.slot);
        std::vector<std::string> files = Textures::skin_files(k.slot);
        files.insert(files.begin(), "");  // 기본
        const int per_row = portrait() ? (k.card ? 4 : 2) : k.card ? 6 : 4;
        ImDrawList* pdl = ImGui::GetWindowDrawList();
        for (size_t i = 0; i < files.size(); ++i) {
          const std::string& file = files[i];
          if (i % per_row) ImGui::SameLine();
          const ImVec2 a = ImGui::GetCursorScreenPos(), b(a.x + ts.x, a.y + ts.y);
          ImGui::PushID(static_cast<int>(i));
          if (ImGui::InvisibleButton("tile", ts)) {
            if (file != cur) {
              tex_.set_skin(k.slot, file);
              changed = true;
            }
            ImGui::CloseCurrentPopup();
          }
          const bool hovered = ImGui::IsItemHovered();
          ImGui::PopID();
          const bool ok = tile(pdl, k, file, a, ts);
          if (file == cur) pdl->AddRect(ImVec2(a.x - 2, a.y - 2), ImVec2(b.x + 2, b.y + 2), IM_COL32(255, 160, 40, 255), 4.0f, 0, 3.0f);
          else if (hovered) pdl->AddRect(a, b, IM_COL32(200, 210, 230, 200), 4.0f, 0, 1.5f);
          if (hovered) {
            if (file.empty()) ImGui::SetTooltip(ok ? wxstr(1550) : wxstr(1549), k.slot);
            else ImGui::SetTooltip("%s%s", file.c_str(), ok ? "" : wxstr(1548));
          }
        }
      }
      ImGui::EndPopup();
    }
    ImGui::Spacing();
    changed |= ImGui::Checkbox(wxstr(1547), &move_anim_);
    if (move_anim_) {
      ImGui::SetNextItemWidth(ImGui::GetFontSize() * 8);
      changed |= ImGui::SliderInt(wxstr(1546), &move_speed_, 25, 400);
    }
    ImGui::EndTabItem();
  }
  if (ImGui::BeginTabItem(wxstr(1545))) {
    changed |= draw_sound_settings();
    ImGui::EndTabItem();
  }
  ImGui::EndTabBar();
  if (changed) save_settings();
}

// 데이터 폴더 <folder>/의 그림(avatars/ 프사, sd/ SD 캐릭터)
static std::vector<std::string> picture_files(const char* folder) {
  std::vector<std::string> out;
  std::error_code ec;
  for (const auto& e : std::filesystem::directory_iterator(std::filesystem::path(wxtest::data_dir()) / folder, ec)) {
    std::string ext = e.path().extension().string();
    std::transform(ext.begin(), ext.end(), ext.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    if (e.is_regular_file() && (ext == ".jpg" || ext == ".jpeg" || ext == ".png")) out.push_back(e.path().filename().string());
  }
  std::sort(out.begin(), out.end());
  return out;
}

void App::draw_avatar(ImDrawList* dl, const std::string& file, ImVec2 a, ImVec2 b) {
  if (file.empty()) return;
  const Texture& t = tex_.path(wxtest::data_dir() + "/avatars/" + file);
  if (!t.id) return;
  // 정사각형 칸을 덮도록 가운데를 잘라 붙인다
  const float sx = (b.x - a.x) / t.w, sy = (b.y - a.y) / t.h, s = std::max(sx, sy);
  const ImVec2 uv0((1 - sx / s) / 2, (1 - sy / s) / 2), uv1(1 - uv0.x, 1 - uv0.y);
  dl->AddImageRounded(t.id, a, b, uv0, uv1, IM_COL32_WHITE, 6.0f);
  dl->AddRect(a, b, IM_COL32(90, 100, 130, 255), 6.0f);
}

std::pair<ImVec2, ImVec2> App::draw_sd(ImDrawList* dl, const std::string& file, ImVec2 a, ImVec2 b, float align) {
  if (file.empty()) return {a, a};
  const Texture& t = tex_.path(wxtest::data_dir() + "/sd/" + file);
  if (!t.id) return {a, a};
  const float s = std::min((b.x - a.x) / t.w, (b.y - a.y) / t.h), w = t.w * s, h = t.h * s;
  const ImVec2 lo(a.x + (b.x - a.x - w) * align, b.y - h), hi(lo.x + w, b.y);
  dl->AddImage(t.id, lo, hi);
  return {lo, hi};
}

// 설정 「플레이어」: 닉네임(방 만들기·들어가기에 쓴다), 프로필 이미지(avatars/의 그림, 플레이어 칸에 보인다),
// 어시스턴트(sd/의 그림, 내 쪽에 서서 양쪽의 대상 지정·선택 알림을 말풍선으로 말한다. 이 PC에서만 보인다)
bool App::draw_player_settings() {
  bool changed = false;
  ImGui::AlignTextToFramePadding();
  ImGui::TextUnformatted(wxstr(1577));
  ImGui::SameLine();
  ImGui::SetNextItemWidth(px(260));
  ImGui::InputTextWithHint("##nick", wxstr(1300), nick_, sizeof nick_);
  changed |= ImGui::IsItemDeactivatedAfterEdit();
  // 그림 칸 제목 + 「폴더 열기」(없으면 만든다)
  auto heading = [&](const char* label, const char* folder, const char* tip) {
    ImGui::Spacing();
    ImGui::AlignTextToFramePadding();
    ImGui::TextUnformatted(label);
    if (tip && ImGui::IsItemHovered()) ImGui::SetTooltip("%s", tip);
#ifndef __ANDROID__  // 폴더를 열어 줄 탐색기가 없다
    ImGui::SameLine();
    ImGui::PushID(folder);
    if (small_button(wxstr(1575))) open_folder(folder);
    ImGui::PopID();
#endif
  };
  heading(wxstr(1576), "avatars", nullptr);
  changed |= pick_picture("avatar", "avatars", avatar_, false);
  heading(wxstr(1586), "sd", wxstr(1585));
  changed |= pick_picture("sd", "sd", sd_, true);
  return changed;
}

bool App::pick_picture(const char* id, const char* folder, std::string& cur, bool sd) {
  bool changed = false;
  std::vector<std::string> files = picture_files(folder);
  files.insert(files.begin(), "");  // 없음
  const float ts = px(72), spacing = ImGui::GetStyle().ItemSpacing.x;
  const float right = ImGui::GetCursorScreenPos().x + ImGui::GetContentRegionAvail().x;
  ImDrawList* dl = ImGui::GetWindowDrawList();
  ImGui::PushID(id);
  for (size_t i = 0; i < files.size(); ++i) {
    if (i > 0 && ImGui::GetItemRectMax().x + spacing + ts <= right) ImGui::SameLine();
    const ImVec2 a = ImGui::GetCursorScreenPos(), b(a.x + ts, a.y + ts);
    ImGui::PushID(static_cast<int>(i));
    if (ImGui::InvisibleButton("tile", ImVec2(ts, ts)) && files[i] != cur) {
      cur = files[i];
      changed = true;
    }
    const bool hovered = ImGui::IsItemHovered();
    ImGui::PopID();
    dl->AddRectFilled(a, b, IM_COL32(28, 32, 44, 255), 6.0f);
    if (files[i].empty()) dl->AddText(ImVec2(a.x + 8, a.y + ts / 2 - ImGui::GetFontSize() / 2), IM_COL32(170, 175, 190, 255), wxstr(1574));
    else if (sd) draw_sd(dl, files[i], ImVec2(a.x + 4, a.y + 4), ImVec2(b.x - 4, b.y - 4));
    else draw_avatar(dl, files[i], a, b);
    if (files[i] == cur) dl->AddRect(ImVec2(a.x - 2, a.y - 2), ImVec2(b.x + 2, b.y + 2), IM_COL32(255, 160, 40, 255), 6.0f, 0, 3.0f);
    else if (hovered) dl->AddRect(a, b, IM_COL32(200, 210, 230, 200), 6.0f, 0, 1.5f);
    if (hovered && !files[i].empty()) ImGui::SetTooltip("%s", files[i].c_str());
  }
  ImGui::PopID();
  return changed;
}

// 소리: 음량·효과음 겹치기·BGM 켜기, 상황마다 BGM(고른 곡 하나 또는 랜덤). 효과음은 sounds/<자리>.* 파일을 바꿔 넣는다
bool App::draw_sound_settings() {
  bool changed = false;
  ImGui::SetNextItemWidth(ImGui::GetFontSize() * 10);
  changed |= ImGui::SliderInt(wxstr(1544), &sounds_.sfx_volume, 0, 100);
  changed |= ImGui::Checkbox(wxstr(1592), &sounds_.stack);
  ImGui::SetNextItemWidth(ImGui::GetFontSize() * 10);
  changed |= ImGui::SliderInt(wxstr(1543), &sounds_.bgm_volume, 0, 100);
  changed |= ImGui::Checkbox("BGM", &sounds_.bgm_on);
#ifndef __ANDROID__  // 폴더를 열어 줄 탐색기가 없다
  ImGui::SameLine();
  if (small_button(wxstr(1593))) {
    std::error_code ec;
    for (const char* k : Sounds::kBgmFolders)  // 상황 폴더를 만들어 둔다
      std::filesystem::create_directories(std::filesystem::path(wxtest::data_dir()) / "sounds" / "bgm" / k, ec);
    open_folder("sounds/bgm");
  }
#endif
  bool picked = false;
  static const int kLabel[] = {1594, 1595, 1596, 1597, 1598}, kTip[] = {0, 0, 0, 1607, 1608};
  float label_w = 0;
  for (int id : kLabel) label_w = std::max(label_w, ImGui::CalcTextSize(wxstr(id)).x);
  for (size_t i = 0; i < std::size(Sounds::kBgmFolders); ++i) {
    const char* k = Sounds::kBgmFolders[i];
    const std::vector<std::string> files = Sounds::bgm_files(k);
    std::string& cur = sounds_.bgm_pick[k];
    char shuffle[64];
    std::snprintf(shuffle, sizeof shuffle, wxstr(1599), static_cast<int>(files.size()));
    ImGui::PushID(k);
    ImGui::AlignTextToFramePadding();
    ImGui::TextUnformatted(wxstr(kLabel[i]));
    if (kTip[i] && ImGui::IsItemHovered()) ImGui::SetTooltip("%s", wxstr(kTip[i]));
    ImGui::SameLine(label_w + ImGui::GetStyle().ItemSpacing.x * 2);
    ImGui::SetNextItemWidth(ImGui::GetFontSize() * 13);
    if (ImGui::BeginCombo("##pick", cur.empty() ? shuffle : cur.c_str())) {
      if (row(shuffle, cur.empty()) && !cur.empty()) {
        cur.clear();
        picked = true;
      }
      for (const std::string& f : files)
        if (row(f.c_str(), f == cur) && f != cur) {
          cur = f;
          picked = true;
        }
      ImGui::EndCombo();
    }
    ImGui::PopID();
  }
  if (picked) sounds_.restart_bgm();
  changed |= picked;
  return changed;
}

bool App::draw_skin_bg(const char* slot, ImVec2 pos, ImVec2 size, int dim) {
  const Texture& bg = tex_.skin(slot);
  if (!bg.id) return false;
  const float sx = size.x / bg.w, sy = size.y / bg.h, s = std::max(sx, sy);
  const float u = (1 - sx / s) / 2, v = (1 - sy / s) / 2;
  const ImVec2 end(pos.x + size.x, pos.y + size.y);
  ImDrawList* dl = ImGui::GetBackgroundDrawList();
  dl->AddImage(bg.id, pos, end, ImVec2(u, v), ImVec2(1 - u, 1 - v));
  dl->AddRectFilled(pos, end, IM_COL32(10, 12, 20, dim));
  return true;
}

// 대전 밖 화면의 배경 그림(textures/menu_bg): 창을 덮도록 잘라 붙인다
// 그림이 없으면 옅은 회로 무늬
void App::draw_menu_bg(ImVec2 size) {
  if (draw_skin_bg("menu_bg", ImVec2(0, 0), size, 90)) return;
  ImDrawList* dl = ImGui::GetBackgroundDrawList();
  // 위는 조금 밝게(유리빛), 아래로 어둡게
  dl->AddRectFilledMultiColor(ImVec2(0, 0), size, theme::bg(), theme::bg(), theme::bg(), theme::bg());
  dl->AddRectFilledMultiColor(ImVec2(0, 0), size, theme::glass(0.07f), theme::glass(0.07f), theme::glass(0), theme::glass(0));
  theme::circuit(dl, ImVec2(0, 0), size, 7, 0.55f);
}

App::~App() {
  ai_stop();
  tex_.set_downloader(nullptr);
}

void App::start_repos() {
  std::vector<RepoConfig> repos;
  std::string err;
  const std::string config = wxtest::data_dir() + "/config/configs.json";
  if (!load_repo_config(config, repos, update_url_, err)) {
    repo_notice_ = err;
    return;
  }
  if (!err.empty()) repo_notice_ = err;
  // 비공개 저장소의 토큰(저장소마다, 자격 증명 관리자)
  auth_skip_ = load_auth_skip(auth_skip_path());
  std::map<std::string, std::string> tokens;
  for (auto& r : repos) token_get(auth_key(r.url), r.token);
  repo_cfgs_ = repos;
  repos_.start(std::move(repos));
  // 카드 그림 받기(urls의 type "pic")
  std::vector<PicSource> pics;
  err.clear();
  load_pic_sources(config, pics, err);
  const std::string user_config = wxtest::data_dir() + "/config/user_configs.json";
  std::error_code ec;
  if (std::filesystem::exists(user_config, ec)) load_pic_sources(user_config, pics, err);
  if (!err.empty() && repo_notice_.empty()) repo_notice_ = err;
  for (const auto& p : pics)
    if (std::string t; token_get(p.key, t)) tokens[p.key] = t;
  pics_.start(std::move(pics), wxtest::data_dir() + "/pics", std::move(tokens), auth_skip_);
  tex_.set_downloader(&pics_);
  if (!update_url_.empty()) updater_.check(update_url_, WX_CLIENT_VERSION);
}

void App::reload_deck_list() {
  decks_.clear();
  std::error_code ec;
  for (const auto& e : std::filesystem::directory_iterator(wxtest::data_dir() + "/decks", ec))
    if (e.path().extension() == ".json") decks_.push_back(e.path().stem().string());
  std::sort(decks_.begin(), decks_.end());
  for (int& d : deck_) d = std::min(d, std::max(0, static_cast<int>(decks_.size()) - 1));
}

void App::draw_menu(ImVec2 size) {
  // 유리판(theme.h): 위에 제목·부제·구분선(오른쪽 위에 버전 태그), 가운데 버튼, 아래 클라이언트·코어 버전
  const float u = theme::unit(), fs = ImGui::GetFontSize();
  const float pad = 26 * u, tfs = fs * 1.7f, sfs = fs * 0.72f, foot_h = fs + 20 * u;
  const float head_h = 20 * u + tfs + 2 * u + sfs + 16 * u;
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, ImVec2(pad, 0));
  ImGui::PushStyleVar(ImGuiStyleVar_WindowBorderSize, 0);
  ImGui::Begin("Batoru Path", nullptr,
               ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoMove |
                   ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_NoBackground);
  ImGui::PopStyleVar(2);
  {
    // 크기는 지난 프레임 것(내용에 맞춰 자란다)
    const ImVec2 wp = ImGui::GetWindowPos(), ws = ImGui::GetWindowSize(), we(wp.x + ws.x, wp.y + ws.y);
    ImDrawList* dl = ImGui::GetWindowDrawList();
    dl->PushClipRect(wp, we, false);
    theme::panel(dl, wp, we, 20251210, 0.45f);
    const float l = wp.x + pad, r = we.x - pad;
    float y = wp.y + 20 * u;
    theme::glow_text(dl, ImVec2(l, y), tfs, IM_COL32_WHITE, "BATORU PATH");
    y += tfs + 2 * u;
    dl->AddText(ImGui::GetFont(), sfs, ImVec2(l + 2 * u, y), theme::line(0.6f), "WIXOSS SIMULATOR");
    // 구분선: 왼쪽은 강조색 굵은 마디, 오른쪽 끝은 노드 점
    y += sfs + 9 * u;
    dl->AddLine(ImVec2(l, y), ImVec2(r - 4 * u, y), theme::line(0.35f), u);
    dl->AddLine(ImVec2(l, y), ImVec2(l + 46 * u, y), theme::hi(), 2.5f * u);
    dl->AddCircleFilled(ImVec2(r - 2 * u, y), 2.2f * u, theme::hi(), 10);
    // 오른쪽 위 버전 태그
    const char* vtag = "v" WX_CLIENT_VERSION;
    const float th = fs * 0.95f, tw = ImGui::GetFont()->CalcTextSizeA(std::min(fs * 0.85f, th * 0.8f), FLT_MAX, 0, vtag).x + 1 + 14 * u;
    theme::tag(dl, ImVec2(r - tw, wp.y + 20 * u + (tfs - th) / 2), vtag, th);
    // 아래: 클라이언트·코어 버전
    const CoreInfo& ci = core_info();
    char ver[160];
    std::snprintf(ver, sizeof ver, wxstr(1534), WX_CLIENT_VERSION, ci.major, ci.minor, ci.from_repo ? wxstr(1406) : wxstr(1533));
    const float vy = we.y - foot_h + 6 * u;
    dl->AddLine(ImVec2(l, vy), ImVec2(r, vy), theme::line(0.18f), u);
    dl->AddText(ImGui::GetFont(), sfs, ImVec2(l, vy + (foot_h - 6 * u - sfs) / 2), theme::line(0.55f), ver);
    dl->PopClipRect();
  }
  ImGui::Dummy(ImVec2(0, head_h));
  const ImVec2 b(portrait() ? size.x * 0.8f : 300 * u, ImGui::GetFrameHeight() * (portrait() ? 1.5f : 1.7f));
  if (!db_.is_open()) {
    ImGui::TextColored(ImVec4(1, 0.4f, 0.4f, 1), wxstr(1518), db_.error().c_str());
    ImGui::TextUnformatted(wxstr(1517));
  }
  for (const auto& w : db_.warnings()) ImGui::TextColored(ImVec4(1, 0.8f, 0.3f, 1), wxstr(1535), w.c_str());
  {
    const CoreInfo& ci = core_info();
    // 클라이언트 업데이트
    switch (updater_.state()) {
      case Updater::Available:
        ImGui::TextColored(ImVec4(0.55f, 0.8f, 1.0f, 1), "%s", updater_.message().c_str());
        ImGui::SameLine();
#ifdef __ANDROID__
        // 앱은 자기를 바꿔 쓸 수 없다: 브라우저로 APK를 받아 설치한다(같은 서명이라 덮어 설치되고 덱·설정은 남는다)
        if (small_button(wxstr(1669))) SDL_OpenURL(updater_.info().apk.c_str());
#else
        if (small_button(wxstr(1532))) updater_.apply(wxtest::data_dir());
#endif
        break;
      case Updater::Downloading:
        ImGui::TextDisabled("%s %d%%", updater_.message().c_str(), updater_.percent());
        break;
      case Updater::Ready:
        ImGui::TextColored(ImVec4(0.5f, 0.9f, 0.5f, 1), "%s", updater_.message().c_str());
        ImGui::SameLine();
        if (small_button(wxstr(1531)) && Updater::restart_self()) quit_ = true;
        break;
      case Updater::Failed: ImGui::TextColored(ImVec4(1, 0.5f, 0.4f, 1), wxstr(1530), updater_.message().c_str()); break;
      default: break;
    }
    if (!ci.skipped.empty()) ImGui::TextColored(ImVec4(1, 0.8f, 0.3f, 1), wxstr(1529), ci.skipped.c_str());
  }
  draw_repo_section();
  if (!repo_notice_.empty()) ImGui::TextColored(ImVec4(1, 0.8f, 0.3f, 1), "%s", repo_notice_.c_str());
  if (theme::plate_button(wxstr(1528), b)) {
    reload_deck_list();
    ai_opponent_ = true;
    screen_ = Screen::Solo;
  }
  if (theme::plate_button(wxstr(1526), b)) screen_ = Screen::DeckEdit;
  if (theme::plate_button(wxstr(1369), b)) {
    reload_replay_list();
    screen_ = Screen::Replay;
  }
  // LAN 배틀(유프로 LAN 창처럼): 방 목록·IP 접속, 방 만들기는 그 안의 팝업
  if (theme::plate_button(wxstr(1650), b)) {
    reload_deck_list();
    my_deck_cached_ = -1;
    screen_ = Screen::Join;
  }
  // 서버: 설정의 서버 목록에서 고르면 그 서버의 방 목록
  if (theme::plate_button(wxstr(1642), b)) {
    reload_deck_list();
    servers_ = load_server_list();
    if (server_sel_ >= static_cast<int>(servers_.size())) server_sel_ = 0;
    server_refresh_ = true;
    screen_ = Screen::Server;
  }
  if (theme::plate_button(wxstr(1471), b)) settings_open_ = true;
  ImGui::Dummy(ImVec2(0, foot_h));
  ImGui::End();
  if (settings_open_) {
    ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Appearing, ImVec2(0.5f, 0.5f));
    // 폭은 고정(미리보기 타일이 이 폭에서 줄을 바꾼다), 높이는 내용에 맞춘다
    const float w = portrait() ? size.x * 0.97f : std::min(640.0f, size.x - 40);
    ImGui::SetNextWindowSizeConstraints(ImVec2(w, 0), ImVec2(w, size.y - 40));
    if (ImGui::Begin(wxstr(1471), &settings_open_, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse))
      draw_display_settings();
    ImGui::End();
  }
}

// 배틀 BGM(사용자 결정): 보통으로 시작해, 내 라이프가 처음 2장 이하가 되면 불리, 상대 라이프가 처음 2장 이하가 되면 유리.
// 둘 다 한 번씩만 바꾸고 나중에 들어간 쪽이 남는다(회복했다가 다시 2장 이하가 돼도 그대로)
void App::update_bgm() {
  const bool battle = game_.running();
  if (!battle || game_.model(viewer_).game().turn_count == 0) {  // 새 대전(라이프 클로스를 놓기 전 0장은 보지 않는다)
    bgm_battle_ = "normal";
    bgm_low_[0] = bgm_low_[1] = false;
  }
  if (!battle) {
    sounds_.set_bgm(screen_ == Screen::DeckEdit ? "deck" : "menu");
    return;
  }
  const FieldModel& m = game_.model(viewer_);
  if (m.game().turn_count > 0)
    for (int i = 0; i < 2; ++i) {
      const int p = i == 0 ? (viewer_ & 1) : 1 - (viewer_ & 1);
      const int z = game_.zone(static_cast<uint8_t>(p), "life_cloth");
      if (!bgm_low_[i] && z >= 0 && m.zone(static_cast<uint16_t>(z)).size() <= 2) {
        bgm_low_[i] = true;
        bgm_battle_ = i == 0 ? "disadvantage" : "advantage";
      }
    }
  sounds_.set_bgm(bgm_battle_);
}

void App::draw() {
  const ImVec2 size = ImGui::GetIO().DisplaySize;
  tex_.begin_frame();
#ifdef __ANDROID__
  touch_scroll();
#endif
  if (!game_.running()) sheet_open_ = false;
  update_bgm();
  sounds_.update();
  poll_online();
  // 저장소를 다 받았으면 대전 밖에서 카드 DB를 다시 읽는다. 코어는 다시 시작해야 바뀐다
  if (repos_.finished() && !repos_applied_ && !game_.running()) {
    repos_applied_ = true;
    bool data = false, core = false;
    for (const auto& s : repos_.status()) {
      if (!s.changed) continue;
      (s.has_core ? core : data) = true;
    }
    if (data) {
      db_.close_all();
      db_.open_all();
      tex_.reload();  // 새로 받은 pics/
      icons_.clear();
      icons_.load(wxtest::data_dirs(), db_.language());
      font_rebuild_ = true;  // 새 카드의 글자
      ed_.results_dirty = true;
      ed_.lists_ready = false;  // 새 DB·스크립트로 필터 선택지를 다시
      reload_deck_list();
    }
    if (core) repo_notice_ = wxstr(1524);
  }
  // 토큰을 넣었거나 메뉴에서 고른 저장소를 다시 받는다(한 번에 하나)
  if (!repos_.running() && !repo_queue_.empty()) {
    const auto [i, fresh] = repo_queue_.front();
    repo_queue_.erase(repo_queue_.begin());
    repos_.start(repo_cfgs_, i, fresh);
    repos_applied_ = false;
  }
  draw_end_dialog();
  if (!game_.running()) draw_auth_popup();
  if (!game_.running()) {
    if (screen_ != Screen::DeckEdit) draw_menu_bg(size);  // 덱 에디터는 자기 배경(deck_bg)
    switch (screen_) {
      case Screen::Menu: draw_menu(size); break;
      case Screen::Solo: draw_setup(size); break;
      case Screen::DeckEdit: draw_deck_editor(size); break;
      case Screen::Host: draw_host(size); break;
      case Screen::Join: draw_join(size); break;
      case Screen::Replay: draw_replay_list(size); break;
      case Screen::Server: draw_server(size); break;
    }
    return;
  }
  // 원격 대전자는 자기 자리에서 본다. 대전자는 시점을 바꾸지 않는다(상대 비공개 정보). 관전자는 공개 정보만 받으므로 바꿔도 된다
  if (game_.remote() && game_.seat() < 2 && viewer_ != game_.seat()) {
    viewer_ = game_.seat();
    pass_to_ = -1;
    picks_.clear();
  }
  // 고르는 사람이 바뀌면 그 사람 시점으로. 핫시트라 넘기는 화면을 먼저 보여 준다.
  // 온라인에서는 하지 않는다(1인 연습 설정 follow_·pass_screen_은 그대로 둔다: 바꿔 두면 온라인 뒤 1인 연습에서 시점이 안 넘어갔다)
  if (follow_ && !online() && !ai_active() && game_.request() && game_.request()->player != viewer_ && pass_to_ < 0) {
    pass_to_ = game_.request()->player;
    picks_.clear();
  }
  if (pass_to_ >= 0) {
    if (!pass_screen_) {
      viewer_ = pass_to_;
      pass_to_ = -1;
    } else {
      draw_pass(size);
      return;
    }
  }
  if (ai_active()) ai_step();
  if (game_.replaying()) replay_tick();
  // 왼쪽: 카드 미리보기 + 탭, 나머지: 장(요청은 장 가운데 줄과 팝업)
  // 아래 줄: 채팅(채팅과 스크립트 오류, YGOPro·CyanPro처럼 늘 떠 있다)
  const float left_w = std::clamp(size.x * 0.22f, 240.0f, 420.0f);
  const float line = ImGui::GetTextLineHeightWithSpacing(), input = ImGui::GetFrameHeightWithSpacing() + 16;
  const float chat_h = std::clamp(size.y * 0.16f, line * 4 + input, line * 8 + input);
  update_moves();
  update_fx();
  if (portrait()) {
    draw_battle_portrait(size);
  } else {
  // 장 배경 그림은 장과 채팅 뒤에 하나로 깐다(정보 패널은 빼고)
  field_bg_ = draw_skin_bg("bg", ImVec2(left_w, 0), ImVec2(size.x - left_w, size.y), 195);
  draw_info_panel(ImVec2(0, 0), ImVec2(left_w, size.y));
  draw_field(ImVec2(left_w, 0), ImVec2(size.x - left_w, size.y - chat_h));
  draw_chat_bar(ImVec2(left_w, size.y - chat_h), ImVec2(size.x - left_w, chat_h));
  draw_prompt();
  draw_skip_confirm();
  draw_moves();
  draw_fx();
  if (game_.replaying()) draw_replay_controls(ImVec2(left_w + (size.x - left_w) * 0.5f, 4));
  }

  draw_drag();
  // 배치 중: 그 카드를 더 낼 수 없게 됐으면 그만둔다
  if (place_handle_) {
    const auto acts = card_actions(place_handle_);
    const bool can = std::any_of(acts.begin(), acts.end(), [](const ReqOption& o) { return o.kind == WX_ACT_PLAY_SIGNI; });
    if (!can) place_handle_ = 0;
  }
  // 우클릭·Esc는 물러나기만 한다. 확정·건너뛰기처럼 게임을 진행하는 일은 버튼으로만
  // 채팅 입력 중의 Esc는 입력 칸에서 나가기만 한다
  if (ImGui::IsMouseClicked(ImGuiMouseButton_Right) ||
      ((ImGui::IsKeyPressed(ImGuiKey_Escape) || ImGui::IsKeyPressed(ImGuiKey_AppBack)) && !ImGui::GetIO().WantTextInput))
    back_out();
  // 스페이스: 고른 카드로 확정(아무것도 안 골랐을 때의 「고르지 않고 진행」은 버튼으로만)
  if (!picks_.empty() && ImGui::IsKeyPressed(ImGuiKey_Space, false) && !ImGui::GetIO().WantTextInput) confirm_requested_ = true;
  if (confirm_requested_) {
    confirm_requested_ = false;
    if (picks_ok()) confirm_picks();
  }
  // 장 수가 정해진 선택은 다 고르면 바로 확정
  const auto& r = game_.request();
  if (auto_confirm_ && r && r->type == WX_REQ_SELECT_CARDS && r->min == r->max && r->max > 0 && picks_.size() == r->max &&
      picks_ok())
    confirm_picks();
}

bool App::picks_ok() const {
  const auto& r = game_.request();
  return r && mine(*r) && r->type == WX_REQ_SELECT_CARDS && picks_.size() >= r->min && picks_.size() <= r->max;
}

void App::confirm_picks() {
  // 그로우할 수 있는데 안 고르고 넘어가면 한 번 더 묻는다(놓치면 되돌릴 수 없다)
  const auto& r = game_.request();
  if (picks_.empty() && !skip_confirm_ && r && r->type == WX_REQ_SELECT_CARDS && r->hint == WX_HINT_GROW &&
      !r->options.empty()) {
    skip_confirm_ = true;
    return;
  }
  skip_confirm_ = false;
  const auto picks = picks_;
  picks_.clear();
  for (uint32_t h : picks) close_piles(h);
  game_.respond(picks);
}

void App::back_out() {
  if (sheet_open_) {
    sheet_open_ = false;
  } else if (skip_confirm_) {
    skip_confirm_ = false;
  } else if (ability_handle_) {
    ability_handle_ = 0;
  } else if (menu_handle_) {
    menu_handle_ = 0;
  } else if (place_handle_) {
    place_handle_ = 0;
  } else if (open_host_) {
    open_host_ = 0;
  } else if (open_zone_ >= 0) {
    open_zone_ = -1;
  } else {
    picks_.clear();
  }
}

void App::draw_skip_confirm() {
  const auto& r = game_.request();
  if (!r || !mine(*r) || r->hint != WX_HINT_GROW) skip_confirm_ = false;
  const char* id = wxstr(1523);
  if (skip_confirm_ && !ImGui::IsPopupOpen(id)) ImGui::OpenPopup(id);
  const ImVec2 ds = ImGui::GetIO().DisplaySize;
  ImGui::SetNextWindowPos(ImVec2(ds.x * 0.5f, ds.y * 0.5f), ImGuiCond_Appearing, ImVec2(0.5f, 0.5f));
  if (!ImGui::BeginPopupModal(id, nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoMove)) return;
  if (!skip_confirm_) {
    ImGui::CloseCurrentPopup();
  } else {
    const float big = ImGui::GetFrameHeight() * (portrait() ? 1.15f : 1.5f);
    ImGui::TextUnformatted(wxstr(1522));
    if (ImGui::Button(wxstr(1521), ImVec2(px(portrait() ? 130 : 160), big))) {
      skip_confirm_ = false;
      ImGui::CloseCurrentPopup();
    }
    ImGui::SameLine();
    if (ImGui::Button(wxstr(1520), ImVec2(px(portrait() ? 190 : 220), big))) {
      ImGui::CloseCurrentPopup();
      confirm_picks();  // skip_confirm_이 켜져 있으므로 다시 묻지 않는다
    }
    ImGui::TextDisabled(wxstr(1519));
  }
  ImGui::EndPopup();
}

void App::draw_setup(ImVec2 size) {
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::Begin(wxstr(1169), nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse);
  if (!db_.is_open()) {
    ImGui::TextColored(ImVec4(1, 0.4f, 0.4f, 1), wxstr(1518), db_.error().c_str());
    ImGui::TextUnformatted(wxstr(1517));
  }
  for (int p = 0; p < 2; ++p) {
    ImGui::PushID(p);
    const char* cur = deck_[p] < static_cast<int>(decks_.size()) ? decks_[deck_[p]].c_str() : "";
    const char* label = p == 0 ? (ai_spectate_ ? wxstr(1516) : wxstr(1515)) : ai_opponent_ ? wxstr(1514) : wxstr(1513);
    if (ImGui::BeginCombo(label, cur)) {
      for (int i = 0; i < static_cast<int>(decks_.size()); ++i)
        if (row(decks_[i].c_str(), i == deck_[p])) deck_[p] = i;
      ImGui::EndCombo();
    }
    ImGui::PopID();
  }
  ImGui::Checkbox(wxstr(1512), &fixed_seed_);
  if (fixed_seed_) {
    ImGui::SameLine();
    ImGui::SetNextItemWidth(ImGui::GetFontSize() * 12);
    ImGui::InputScalar("##seed", ImGuiDataType_U64, &seed_);
  } else {
    ImGui::SameLine();
    ImGui::TextDisabled(wxstr(1511), static_cast<unsigned long long>(seed_));
  }
  ImGui::Checkbox(wxstr(1510), &practice_);
  ImGui::Checkbox(wxstr(1509), &ai_opponent_);
  if (!ai_opponent_) ai_spectate_ = false;
  if (ai_opponent_) {
    ImGui::Checkbox(wxstr(1508), &ai_spectate_);
    ImGui::SetNextItemWidth(ImGui::GetFontSize() * 8);
    ImGui::SliderFloat(wxstr(1446), &ai_delay_, 0.0f, 3.0f, "%.1f");
  } else {
    ImGui::Checkbox(wxstr(1435), &pass_screen_);
  }
  if (ImGui::Button(wxstr(1507), ImVec2(portrait() ? px(170) : 0, 0))) quick_start();
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1086))) screen_ = Screen::Menu;
  if (!error_.empty()) ImGui::TextColored(ImVec4(1, 0.4f, 0.4f, 1), "%s", error_.c_str());
  ImGui::End();
}

void App::pick_decks(const std::string& a, const std::string& b) {
  for (size_t i = 0; i < decks_.size(); ++i) {
    if (decks_[i] == a) deck_[0] = static_cast<int>(i);
    if (decks_[i] == b) deck_[1] = static_cast<int>(i);
  }
}

void App::quick_start() {
  screen_ = Screen::Solo;  // 대전이 끝나면 설정 화면으로 돌아온다
  if (decks_.empty()) return;
  wxtest::DeckFile d[2];
  error_.clear();
  for (int p = 0; p < 2 && error_.empty(); ++p)
    wxtest::load_deck(wxtest::data_dir() + "/decks/" + decks_[deck_[p]] + ".json", db_, d[p], error_);
  if (!fixed_seed_) {
    std::random_device rd;
    seed_ = (static_cast<uint64_t>(rd()) << 32) | rd();
  }
  ai_stop();
  if (error_.empty() && ai_opponent_) ai_start(kAiSeat, d[kAiSeat], decks_[deck_[kAiSeat]]);
  if (error_.empty() && ai_opponent_ && ai_spectate_) ai_start(0, d[0], decks_[deck_[0]]);
  ai_paused_ = false;
  if (error_.empty() && game_.start(d[0], d[1], seed_, practice_, error_)) {
    if (ai_opponent_) game_.record().side[kAiSeat].name = "AI";
    if (ai_opponent_ && ai_spectate_) game_.record().side[0].name = "AI";
    if (ai_opponent_ && !ai_spectate_ && nick_[0]) game_.record().side[1 - kAiSeat].name = nick_;  // AI전의 내 자리는 닉네임
    viewer_ = ai_spectating() ? 0 : ai_active() ? 1 - kAiSeat : game_.request() ? game_.request()->player : 0;
    picks_.clear();
    open_zone_ = -1;
    open_host_ = 0;
  }
}

void App::auto_play(int n, uint64_t seed, uint32_t until_hint) {
  std::mt19937_64 rng(seed);
  auto pick = [&](size_t k) { return static_cast<size_t>(rng() % k); };
  int ai_moves = 0;
  const bool anim = game_.animate();
  game_.set_animate(false);  // 연출 없이 바로 진행
  for (int i = 0, fails = 0; i < n && game_.request() && fails < 50; ++i) {
    if (ai_active() && game_.request()->player <= 1 && ai_[game_.request()->player].ai) {  // AI 차례는 AI가 답한다(n에 세지 않는다)
      ai_answer();
      --i;
      if (++ai_moves > 100000) break;
      continue;
    }
    const Request r = *game_.request();
    if (until_hint && r.hint == until_hint) break;
    std::vector<uint32_t> res;
    if (r.type == WX_REQ_YES_NO) {
      res.push_back(static_cast<uint32_t>(pick(2)));
    } else if (r.type == WX_REQ_SELECT_CARDS) {
      std::vector<uint32_t> all;
      for (const auto& o : r.options) all.push_back(o.handle);
      std::shuffle(all.begin(), all.end(), rng);
      const size_t hi = std::min<size_t>(r.max, all.size());
      const size_t k = r.min + (hi > r.min ? pick(hi - r.min + 1) : 0);
      res.assign(all.begin(), all.begin() + std::min(k, all.size()));
    } else if (!r.options.empty()) {
      // 행동 선택: 끝내기는 가끔만
      size_t k = pick(r.options.size());
      if (r.type == WX_REQ_SELECT_ACTION && r.options[k].kind == WX_ACT_END && r.options.size() > 1 && pick(4)) k = pick(r.options.size());
      res.push_back(r.options[k].value);
    }
    if (game_.respond(res)) {
      fails = 0;
    } else if (++fails % 10 == 0 && r.cancelable) {
      game_.cancel();
    }
  }
  game_.set_animate(anim);
  viewer_ = game_.request() ? game_.request()->player : 0;
  picks_.clear();
}

void App::draw_pass(ImVec2 size) {
  ImGui::SetNextWindowPos(ImVec2(size.x * 0.5f, size.y * 0.5f), ImGuiCond_Always, ImVec2(0.5f, 0.5f));
  ImGui::Begin(wxstr(1506), nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse);
  ImGui::Text(wxstr(1505), pass_to_ + 1);
  if (ImGui::Button(wxstr(1504), ImVec2(px(200), px(40)))) {
    viewer_ = pass_to_;
    pass_to_ = -1;
  }
  ImGui::End();
}

bool App::selectable(uint32_t handle) const {
  const auto& r = game_.request();
  if (!r || !mine(*r) || r->type != WX_REQ_SELECT_CARDS) return false;
  return std::any_of(r->options.begin(), r->options.end(), [&](const ReqOption& o) { return o.handle == handle; });
}

// 실제 카드처럼 아이콘 오른쪽 아래 모서리에 겹친 흰 굵은 수(검은 외곽). 아이콘 오른쪽으로 더 차지하는 너비
float App::icon_count(ImDrawList* dl, float right, float bottom, float size, const std::string& num, bool draw) {
  const float nw = ImGui::GetFont()->CalcTextSizeA(size, FLT_MAX, 0, num.c_str()).x + 1;
  if (draw) {
    const ImVec2 np(right - nw * 0.55f, bottom - size * 0.92f);
    const float o = std::max(1.0f, size * 0.12f);
    for (int k = 0; k < 16; ++k) {  // 외곽
      const float a = k * 3.14159265f / 8;
      dl->AddText(nullptr, size, ImVec2(np.x + std::cos(a) * o, np.y + std::sin(a) * o), IM_COL32(35, 24, 21, 255), num.c_str());
    }
    for (float d : {0.0f, 1.0f})  // 굵게
      dl->AddText(nullptr, size, ImVec2(np.x + d, np.y), IM_COL32_WHITE, num.c_str());
  }
  return nw * 0.45f + 1;
}

// 에나 코스트: 실제 카드처럼 색 아이콘 오른쪽 아래에 필요한 수를 작게. 코스트 0이면 카드 색 아이콘에 0
void App::cost_icons(const char* label, const std::string& cost, uint8_t card_color) {
  static const std::pair<char, const char*> kSyms[] = {
      {'W', "《白》"}, {'R', "《赤》"}, {'U', "《青》"}, {'G', "《緑》"}, {'B', "《黒》"}, {'C', "《無》"},
  };
  std::vector<std::pair<std::string, int>> parts;  // 아이콘 토큰(또는 글자), 수
  for (size_t i = 0; i < cost.size(); ++i) {
    if (cost[i] != '{') continue;
    const size_t j = cost.find('}', i);
    if (j == std::string::npos) break;
    const std::string sym = cost.substr(i + 1, j - i - 1);
    std::string tok = "{" + sym + "}";
    for (const auto& [c, t] : kSyms)
      if (sym.size() == 1 && sym[0] == c) tok = t;
    auto it = std::find_if(parts.begin(), parts.end(), [&](const auto& p) { return p.first == tok; });
    if (it == parts.end()) parts.push_back({tok, 1});
    else ++it->second;
    i = j;
  }
  if (parts.empty()) {
    static const std::pair<uint8_t, const char*> kColors[] = {
        {wx::COLOR_WHITE, "《白》"}, {wx::COLOR_RED, "《赤》"},   {wx::COLOR_BLUE, "《青》"},
        {wx::COLOR_GREEN, "《緑》"}, {wx::COLOR_BLACK, "《黒》"},
    };
    std::string tok = "《無》";
    for (const auto& [bit, t] : kColors)
      if (card_color & bit) {
        tok = t;
        break;
      }
    parts.push_back({tok, 0});
  }
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const ImU32 dim = ImGui::GetColorU32(ImGuiCol_TextDisabled);
  const float fs = ImGui::GetFontSize(), icon = fs * 1.25f, small = fs * 0.8f;
  const ImVec2 at = ImGui::GetCursorScreenPos();
  dl->AddText(ImVec2(at.x, at.y + (icon - fs) / 2), dim, label);
  float x = at.x + ImGui::CalcTextSize(label).x + fs * 0.5f;
  for (const auto& [tok, n] : parts) {
    std::string path;
    // 카드 왼쪽 위 코스트 모양(《白コスト》), 없으면 텍스트 아이콘(《白》)
    std::string cost_tok = tok;
    if (tok.size() > 6 && tok.compare(tok.size() - 3, 3, "》") == 0) cost_tok = tok.substr(0, tok.size() - 3) + "コスト》";
    for (const auto& t : {cost_tok, tok}) {
      for (const auto& seg : icons_.split(t))
        if (!seg.image.empty()) path = seg.image;
      if (!path.empty()) break;
    }
    const Texture& t = path.empty() ? Texture{} : tex_.path(path);
    if (t.id) dl->AddImage(t.id, ImVec2(x, at.y), ImVec2(x + icon, at.y + icon));
    else dl->AddText(ImVec2(x, at.y + (icon - fs) / 2), dim, tok.c_str());
    const float w = t.id ? icon : ImGui::CalcTextSize(tok.c_str()).x;
    x += w + icon_count(dl, x + w, at.y + icon, small, std::to_string(n)) + fs * 0.45f;
  }
  ImGui::Dummy(ImVec2(x - at.x, icon + small * 0.3f));
}

std::string App::action_label(const ReqOption& o) {
  std::string card = o.handle ? game_.card_label(viewer_, o.handle) : "";
  switch (o.kind) {
    case WX_ACT_END: return wxstr(1503);
    case WX_ACT_PLAY_SIGNI: {
      std::string z = o.zone < game_.zones().size() ? zone_label(game_.zones()[o.zone].name) : "";
      return wxstr(1502) + card + " -> " + z;
    }
    case WX_ACT_REMOVE: return wxstr(1501);
    case WX_ACT_USE: return wxstr(1500) + card;
    case WX_ACT_ABILITY: return "【起】: " + card;
    case WX_ACT_GROW: return wxstr(1499) + card;
    case WX_ACT_KEY: return wxstr(1498) + card;
    case WX_ACT_RESONA: return wxstr(1497) + card;
    default: return "?";
  }
}

// 가운데 팝업. 장에서 바로 고를 수 없을 때만 뜬다:
// 예/아니오, 모드·숫자·순서 고르기, 장에 안 보이는 후보 카드(루리그 덱·덱 속·트래시·아래 카드 등)
void App::draw_prompt() {
  const auto& req = game_.request();
  prompt_needed_ = false;
  if (!req || !mine(*req)) return;
  if (prompt_serial_ != game_.request_serial()) {
    prompt_serial_ = game_.request_serial();
    prompt_frame_ = ImGui::GetFrameCount();
    prompt_collapsed_ = false;
  }
  const Request r = *req;  // 응답하면 요청이 바뀌므로 복사해 둔다
  std::vector<uint32_t> hidden;
  if (r.type == WX_REQ_SELECT_CARDS)
    for (const auto& o : r.options)
      if (!shown_on_field(o.handle)) hidden.push_back(o.handle);
  // 카드를 고르는 창은 패 자리를 덮으므로, 패에도 후보가 있으면 같이 늘어놓는다
  if (!hidden.empty())
    for (const auto& o : r.options)
      if (static_cast<int>(game_.card(viewer_, o.handle).zone) == game_.zone(static_cast<uint8_t>(viewer_), "hand") && shown_on_field(o.handle))
        hidden.push_back(o.handle);
  // 존 고르기는 장의 칸을 누르면 되지만, 장에 없는 존(덱 등)도 있을 수 있어 같이 띄운다
  const bool need = r.type == WX_REQ_YES_NO || r.type == WX_REQ_SELECT_OPTION || !hidden.empty();
  if (!need) return;
  prompt_needed_ = true;
  if (ImGui::IsKeyPressed(ImGuiKey_Tab, false) && !ImGui::GetIO().WantTextInput) prompt_collapsed_ = !prompt_collapsed_;

  const bool choose_cards = r.type == WX_REQ_SELECT_CARDS;
  if (choose_cards) {
    if (ImGui::GetIO().KeyShift && !ImGui::GetIO().WantTextInput) return;  // Shift를 누르고 있는 동안 숨긴다(장을 보려고)
    // 장을 가리지 않게 맨 아래(패와 그 밑의 채팅 자리)에 띄운다. 요청마다 자리를 다시 잡고(창 크기가 정해지는 두 프레임 동안), 그 뒤에는 옮길 수 있다
    ImGui::SetNextWindowPos(ImVec2(field_center_.x, (portrait() ? field_max_.y : ImGui::GetIO().DisplaySize.y) - 4),
                            ImGui::GetFrameCount() - prompt_frame_ < 3 ? ImGuiCond_Always : ImGuiCond_Appearing, ImVec2(0.5f, 1.0f));
  } else {
    // 처음에는 가운데 줄 바로 위(상대 쪽)에 띄운다. 옮기면 그 자리를 기억한다
    // 폰은 맨 아래에: 상대 장을 덜 가리고, 모드 설명이 길어도 선택지가 잘리지 않는다
    const bool tall = portrait();
    ImGui::SetNextWindowPos(ImVec2(field_center_.x, tall ? field_max_.y - 4 : field_center_.y - 30), tall ? ImGuiCond_Always : ImGuiCond_FirstUseEver,
                            ImVec2(0.5f, 1.0f));
    if (tall) ImGui::SetNextWindowSizeConstraints(ImVec2(0, 0), ImVec2(FLT_MAX, field_max_.y - field_min_.y));
  }
  const std::string title = std::string(hint_name(r.hint)) + (choose_cards ? "###prompt_cards" : "###prompt");
  ImGui::PushStyleColor(ImGuiCol_WindowBg, IM_COL32(24, 28, 40, 255));
  // 접으면 제목 줄만 남는다(제목 줄의 화살표·더블클릭, Tab, 가운데 줄의 버튼)
  ImGui::SetNextWindowCollapsed(prompt_collapsed_, ImGuiCond_Always);
  const bool shown = ImGui::Begin(title.c_str(), nullptr, ImGuiWindowFlags_AlwaysAutoResize);
  ImGui::PopStyleColor();
  prompt_collapsed_ = ImGui::IsWindowCollapsed();
  // 큰 창이 위로 넘쳐 제목 줄(접기 화살표)이 화면 밖으로 나가지 않게
  if (const ImVec2 wp = ImGui::GetWindowPos(); wp.y < 0) ImGui::SetWindowPos(ImVec2(wp.x, 0));
  prompt_top_ = ImGui::GetWindowPos().y;
  prompt_top_frame_ = ImGui::GetFrameCount();
  if (!shown) {
    ImGui::End();
    return;
  }
  const float big = ImGui::GetFrameHeight() * (portrait() ? 1.15f : 1.5f);
  const std::string& retry = game_.retry(viewer_);
  if (!retry.empty()) ImGui::TextColored(ImVec4(1, 0.5f, 0.4f, 1), wxstr(1153), retry.c_str());
  // 무엇에 대한 요청인가: 작은 그림 + 이름
  if (r.source) {
    option_card(r.source, px(48.0f));
    ImGui::SameLine();
    ImGui::BeginGroup();
    source_label(r.source);
    if (r.source_desc && !game_.db().desc_text(r.source_desc).empty())
      desc_text(r.source_desc, portrait() ? px(310.0f) : 360.0f);
    else
      ImGui::TextDisabled(wxstr(1496));
    ImGui::EndGroup();
  }
  const bool option_cards =
      std::any_of(r.options.begin(), r.options.end(), [](const ReqOption& o) { return o.handle != 0; });

  switch (r.type) {
    case WX_REQ_YES_NO:
      if (ImGui::Button(wxstr(1495), ImVec2(px(140), big))) game_.respond({1});
      ImGui::SameLine();
      if (ImGui::Button(wxstr(1494), ImVec2(px(140), big))) game_.respond({0});
      break;
    case WX_REQ_SELECT_OPTION:
      // 선택지마다 카드가 있으면(동시 트리거 순서 등) 카드 그림을 누른다
      if (option_cards && r.type == WX_REQ_SELECT_OPTION) {
        if (r.hint == WX_HINT_TRIGGER_ORDER) ImGui::TextDisabled(wxstr(1493));
        const float w = px(64.0f);
        for (size_t i = 0; i < r.options.size(); ++i) {
          const ReqOption& o = r.options[i];
          ImGui::PushID(static_cast<int>(i));
          bool pressed = o.handle ? option_card(o.handle, w) : ImGui::Button("?", ImVec2(w, w * 88.0f / 63.0f));
          ImGui::SameLine();
          ImGui::BeginGroup();
          if (o.handle) source_label(o.handle);
          desc_text(o.desc, px(portrait() ? 285.0f : 360.0f));
          pressed |= ImGui::Button(wxstr(1492));
          ImGui::EndGroup();
          ImGui::PopID();
          if (pressed) {
            game_.respond({o.value});
            break;
          }
        }
        break;
      }
      if (r.hint == WX_HINT_ANNOUNCE || r.hint == WX_HINT_BOND) {  // 카드명 선언: 이름으로 찾는다. 비어 있으면 자기 카드(絆은 후보 안에서만)
        ImGui::SetNextItemWidth(px(300));
        ImGui::InputTextWithHint("##announce", wxstr(1491), announce_, sizeof announce_);
        std::vector<uint32_t> cids;
        if (r.hint == WX_HINT_BOND) {
          for (const auto& o : r.options) {
            const auto& t = game_.db().text_of(o.value);
            if (!announce_[0] || t.name.find(announce_) != std::string::npos) cids.push_back(o.value);
          }
        } else if (announce_[0]) {
          for (const auto& e : game_.db().all_cards())
            if (cids.size() < 50 && (e.name.find(announce_) != std::string::npos || e.name_ja.find(announce_) != std::string::npos))
              cids.push_back(e.cid);
        } else {
          for (const auto& o : r.options) cids.push_back(o.value);
        }
        ImGui::BeginChild("names", ImVec2(px(420), px(260)));
        for (uint32_t cid : cids) {
          ImGui::PushID(static_cast<int>(cid));
          const bool pressed = row(game_.db().text_of(cid).name.c_str());
          if (ImGui::IsItemHovered()) {
            preview_cid_ = preview_idx_cid_ = cid;
            preview_idx_ = 1;
          }
          ImGui::PopID();
          if (pressed) {
            announce_[0] = 0;
            game_.respond({cid});
            break;
          }
        }
        ImGui::EndChild();
        break;
      }
      if (r.hint == WX_HINT_CLASS) {  // 클래스 선언: 이 대전의 클래스 이름 목록, 이름으로 거른다
        ImGui::SetNextItemWidth(px(300));
        ImGui::InputTextWithHint("##class", wxstr(1613), announce_, sizeof announce_);
        ImGui::BeginChild("classes", ImVec2(px(420), px(260)));
        for (const auto& o : r.options) {
          const std::string name = game_.db().class_name(o.value);
          if (announce_[0] && name.find(announce_) == std::string::npos) continue;
          ImGui::PushID(static_cast<int>(o.value));
          const bool pressed = row(name.c_str());
          ImGui::PopID();
          if (pressed) {
            announce_[0] = 0;
            game_.respond({o.value});
            break;
          }
        }
        ImGui::EndChild();
        break;
      }
      if (r.max > 1) ImGui::TextDisabled(r.min == r.max ? wxstr(1490) : wxstr(1489), r.min, r.max);
      if (r.hint == WX_HINT_ZONE) ImGui::TextDisabled(wxstr(1488));
      for (const auto& o : r.options) {
        std::string label;
        if (r.hint == WX_HINT_ZONE && o.value < game_.zones().size())
          label = "P" + std::to_string(game_.zones()[o.value].owner + 1) + " " + zone_label(game_.zones()[o.value].name);
        else if (r.hint == WX_HINT_DECLARE)
          label = std::to_string(o.value);
        else if (r.hint == WX_HINT_PILE)
          label = std::string(o.value & 1 ? wxstr(1487) : wxstr(1486)) + wxstr(1485) + std::to_string(o.value / 2) + wxstr(1484);
        else if (r.hint == WX_HINT_MODE && o.desc && !game_.db().desc_text(o.desc).empty())
          label = game_.db().desc_text(o.desc);
        else if (r.hint == WX_HINT_MODE)
          label = wxstr(1483) + std::to_string(o.value + 1);
        else
          label = std::to_string(o.value + 1) + wxstr(1482);
        // 긴 문장(모드 설명)은 버튼 안에서 줄바꿈한다
        const float wrap = px(400.0f), pad = ImGui::GetStyle().FramePadding.x;
        const std::string shown_text = label.substr(0, label.find("##"));
        const ImVec2 ts = rich_text_at(nullptr, ImVec2(0, 0), shown_text, wrap - pad * 2, 0, false);
        const bool wide = ts.x > px(290) - pad * 2 || ts.y > ImGui::GetFontSize() * 1.5f;
        ImGui::PushID(static_cast<int>(o.value));
        const auto chosen = std::find(picks_.begin(), picks_.end(), o.value);
        const bool on = r.max > 1 && chosen != picks_.end();
        if (on) ImGui::PushStyleColor(ImGuiCol_Button, IM_COL32(190, 110, 30, 255));
        const bool pressed = wide ? text_button("##o", shown_text, wrap) : ImGui::Button(label.c_str(), ImVec2(px(290), 0));
        if (on) ImGui::PopStyleColor();
        ImGui::PopID();
        if (pressed && r.max > 1) {  // 여러 개: 눌러서 켜고 끈다
          if (on) picks_.erase(chosen);
          else if (picks_.size() < r.max) picks_.push_back(o.value);
        } else if (pressed) {
          game_.respond({o.value});
          break;
        }
      }
      if (r.max > 1) {
        ImGui::BeginDisabled(picks_.size() < r.min);
        if (ImGui::Button(wxstr(1156), ImVec2(px(140), big))) {
          const auto picks = picks_;
          picks_.clear();
          game_.respond(picks);
        }
        ImGui::EndDisabled();
      }
      break;
    case WX_REQ_SELECT_CARDS: {
      if (r.min == r.max)
        ImGui::Text(wxstr(1481), r.min, picks_.size(), r.max);
      else
        ImGui::Text(wxstr(1480), r.min, r.max, picks_.size());
      // 후보 그림: 있는 존별로 묶는다. 두 줄을 넘으면 스크롤
      std::vector<std::pair<std::string, std::vector<uint32_t>>> groups;
      for (uint32_t h : hidden) {
        const wx_card_info c = game_.card(viewer_, h);
        std::string where;
        if (!c.host && c.zone < game_.zones().size()) {
          const ZoneMeta& z = game_.zones()[c.zone];
          where = std::string(static_cast<int>(z.owner) == viewer_ ? wxstr(1120) : wxstr(1119)) + " · " + zone_label(z.name);
        }
        auto g = std::find_if(groups.begin(), groups.end(), [&](const auto& x) { return x.first == where; });
        if (g == groups.end()) g = groups.insert(groups.end(), {where, {}});
        g->second.push_back(h);
      }
      const float pad = 8.0f, room = (field_max_.x - field_min_.x) * 0.9f;
      const float w = portrait() ? room / 5 - pad : 100.0f, row_h = w * 88.0f / 63.0f + pad, line = ImGui::GetTextLineHeightWithSpacing();
      const int max_row = std::clamp(static_cast<int>(room / (w + pad)), 3, 10);
      int per_row = 1;
      for (const auto& g : groups) per_row = std::max(per_row, std::min(max_row, static_cast<int>(g.second.size())));
      float total = 0;
      for (const auto& g : groups)
        total += (g.first.empty() ? 0 : line) + ImGui::GetStyle().ItemSpacing.y +
                 static_cast<float>((static_cast<int>(g.second.size()) + per_row - 1) / per_row) * row_h;
      const ImVec2 wp = ImGui::GetStyle().WindowPadding;
      const float limit = 2 * row_h + 2 * line;
      const float cw = static_cast<float>(per_row) * (w + pad) + wp.x * 2 + (total > limit ? ImGui::GetStyle().ScrollbarSize : 0);
      ImGui::BeginChild("cands", ImVec2(cw, std::min(total, limit) + wp.y * 2), ImGuiChildFlags_Borders);
      for (const auto& g : groups) {
        if (!g.first.empty()) ImGui::TextDisabled("%s", g.first.c_str());
        draw_thumbs(g.second, w);
      }
      ImGui::EndChild();
      if (!portrait()) ImGui::TextDisabled(wxstr(1479));
      ImGui::BeginDisabled(!picks_ok());
      if (ImGui::Button(picks_.empty() && r.min == 0 ? wxstr(r.hint == WX_HINT_REARRANGE ? 1685 : 1157) : wxstr(1156), ImVec2(px(portrait() ? 130 : 160), big))) confirm_picks();
      ImGui::EndDisabled();
      ImGui::SameLine();
      if (ImGui::Button(wxstr(1080), ImVec2(px(portrait() ? 70 : 80), big))) picks_.clear();
      break;
    }
  }
  const bool below = portrait() && r.type == WX_REQ_SELECT_OPTION;  // 선택지가 폭을 다 쓴다: 취소·접기는 아랫줄에
  if (r.cancelable) {
    if (!below) ImGui::SameLine();
    if (ImGui::Button(wxstr(1077), ImVec2(px(portrait() ? 70 : 80), big))) {
      picks_.clear();
      game_.cancel();
    }
  }
  if (r.type == WX_REQ_YES_NO || r.type == WX_REQ_SELECT_CARDS || r.cancelable) ImGui::SameLine();
  if (ImGui::Button(wxstr(1478), ImVec2(px(portrait() ? 70 : 80), big))) prompt_collapsed_ = true;
  if (ImGui::IsItemHovered()) ImGui::SetTooltip(wxstr(1477));
  ImGui::End();
}

void App::draw_log() {
  const auto& log = game_.log(viewer_);
  const ImVec4 kMe(0.55f, 0.8f, 1.0f, 1), kOpp(1.0f, 0.6f, 0.5f, 1);
  auto who_text = [&](int who) { return who == viewer_ ? wxstr(1120) : wxstr(1119); };
  ImGui::BeginChild("lines");
  for (const auto& l : log) {
    ImGui::BeginGroup();
    switch (l.kind) {
      case LogLine::Turn:
        ImGui::Spacing();
        ImGui::PushStyleColor(ImGuiCol_Text, l.who == viewer_ ? kMe : kOpp);
        ImGui::SeparatorText((l.text + " · " + who_text(l.who)).c_str());
        ImGui::PopStyleColor();
        break;
      case LogLine::Phase: ImGui::TextDisabled("  %s", l.text.c_str()); break;
      case LogLine::System:
        if (l.who >= 0)
          ImGui::TextColored(ImVec4(1, 0.85f, 0.3f, 1), "%s: %s", l.text.c_str(), who_text(l.who));
        else
          ImGui::TextColored(ImVec4(1, 0.85f, 0.3f, 1), "%s", l.text.c_str());
        break;
      case LogLine::Error: ImGui::TextColored(ImVec4(1, 0.4f, 0.4f, 1), "%s", l.text.c_str()); break;
      case LogLine::Activate: {
        // 발동: 카드 그림을 내 것은 오른쪽 끝, 상대 것은 왼쪽 끝에. 첫 줄 「카드명 효과 발동」, 아래에 그 효과 문장
        // (설명 번호가 없으면 카드 텍스트 전문)
        ImDrawList* dl = ImGui::GetWindowDrawList();
        const bool mine = l.who == viewer_;
        const float W = ImGui::GetContentRegionAvail().x, fs = ImGui::GetFontSize();
        const float tw = fs * 2.6f, th = tw * 88.0f / 63.0f, gap = 6.0f;
        const ImVec2 p = ImGui::GetCursorScreenPos();
        ImGui::Dummy(ImVec2(0, 2));
        const ImVec2 at(p.x, p.y + 2);
        const ImVec2 img(mine ? at.x + W - tw : at.x, at.y);
        const float tx = mine ? at.x : at.x + tw + gap, text_w = std::max(fs * 4, W - tw - gap);
        if (const Texture& t = l.cid ? tex_.card(l.cid, l.print) : Texture{}; t.id)
          dl->AddImage(t.id, img, ImVec2(img.x + tw, img.y + th));
        else
          dl->AddRectFilled(img, ImVec2(img.x + tw, img.y + th), IM_COL32(40, 44, 56, 255), 4.0f);
        dl->AddRect(img, ImVec2(img.x + tw, img.y + th), ImGui::GetColorU32(mine ? kMe : kOpp), 4.0f, 0, 1.5f);
        const std::string head = (l.cid ? game_.db().text_of(l.cid).name : std::string(wxstr(1118))) + " " + l.text;
        const ImVec2 hs = rich_text_at(dl, ImVec2(tx, at.y), head, text_w, ImGui::GetColorU32(mine ? kMe : kOpp));
        // 모드를 골랐으면 효과 전문 대신 고른 모드의 문장만(MSG_CHOICE)
        std::string body;
        for (uint32_t m : l.modes)
          if (const std::string t = game_.db().desc_text(m); !t.empty()) body += (body.empty() ? "" : "\n") + t;
        if (body.empty() && l.desc) body = game_.db().desc_text(l.desc);
        if (body.empty() && l.cid) body = game_.db().text_of(l.cid).ability;
        if (!l.targets.empty()) {
          std::string t = wxstr(1476);
          for (uint32_t c : l.targets) t += " " + (c ? game_.db().text_of(c).name : std::string(wxstr(1118)));
          body += (body.empty() ? "" : "\n") + t;
        }
        if (!l.declared.empty()) body += (body.empty() ? "" : "\n") + (wxstr(1125) + l.declared);
        ImVec2 bs(0, 0);
        if (!body.empty())
          bs = rich_text_at(dl, ImVec2(tx, at.y + hs.y + 2), body, text_w, ImGui::GetColorU32(ImGuiCol_TextDisabled));
        ImGui::Dummy(ImVec2(W, std::max(th, hs.y + 2 + bs.y) + 2));
        break;
      }
      case LogLine::Normal: {
        ImGui::TextColored(l.who == viewer_ ? kMe : kOpp, "%s", l.who < 0 ? "  " : who_text(l.who));
        ImGui::SameLine();
        std::string t = l.text;
        if (l.cid) t += ": " + game_.db().text_of(l.cid).name;
        if (l.count > 1) t += "  ×" + std::to_string(l.count);
        ImGui::PushTextWrapPos(0.0f);
        ImGui::TextUnformatted(t.c_str());
        if (const std::string d = l.desc ? game_.db().desc_text(l.desc) : std::string(); !d.empty())
          rich_text("  " + d, 0, ImGui::GetColorU32(ImGuiCol_TextDisabled));
        ImGui::PopTextWrapPos();
        break;
      }
    }
    ImGui::EndGroup();
    if (l.cid && ImGui::IsItemHovered()) preview_cid_ = l.cid;
  }
  for (const auto& l : game_.log(WX_VIEW_ALL))
    if (l.kind == LogLine::Error) ImGui::TextColored(ImVec4(1, 0.4f, 0.4f, 1), "%s", l.text.c_str());
  if (log.size() != last_log_size_) {
    ImGui::SetScrollHereY(1.0f);
    last_log_size_ = log.size();
  }
  ImGui::EndChild();
}

void App::draw_info_panel(ImVec2 pos, ImVec2 size) {
  ImGui::SetNextWindowPos(pos);
  ImGui::SetNextWindowSize(size);
  ImGui::Begin(wxstr(1475), nullptr,
               ImGuiWindowFlags_NoMove | ImGuiWindowFlags_NoResize | ImGuiWindowFlags_NoCollapse |
                   ImGuiWindowFlags_NoTitleBar |
                   (portrait() ? 0 : ImGuiWindowFlags_NoBringToFrontOnFocus));  // 배경 창(장과 같다). 세로 화면은 위에 뜨는 창
  // 카드 그림: 패널 폭에 맞추되 높이는 패널의 절반까지
  const float avail = ImGui::GetContentRegionAvail().x;
  const int idx = preview_idx_cid_ == preview_cid_ ? preview_idx_ : 1;
  const Texture& t = preview_cid_ ? tex_.card_full(preview_cid_, idx) : Texture{};
  const float ratio = t.id ? static_cast<float>(t.h) / t.w : 88.0f / 63.0f;
  // 덱 에디터에서 판본 줄을 띄울 때는 그림을 조금 줄인다
  const bool strip = !game_.running() && screen_ == Screen::DeckEdit && ed_.sel >= 0;
  const float max_h = size.y * (strip ? 0.42f : 0.5f);
  float w = avail, h = avail * ratio;
  if (h > max_h) {
    h = max_h;
    w = h / ratio;
  }
  ImGui::SetCursorPosX(ImGui::GetCursorPosX() + (avail - w) * 0.5f);
  {
    // 그림 뒤에 옅은 회로, 그림 둘레는 얇은 선 + 모서리 괄호. 오른쪽 끝은 장과 가르는 얇은 선(위쪽 마디는 강조색)
    ImDrawList* dl = ImGui::GetWindowDrawList();
    const float u = theme::unit();
    const ImVec2 p = ImGui::GetCursorScreenPos(), end(pos.x + size.x, pos.y + size.y);
    dl->PushClipRect(pos, end, false);
    theme::circuit(dl, pos, ImVec2(end.x, p.y + h + 10 * u), 77, 0.6f);
    theme::brackets(dl, p, ImVec2(p.x + w, p.y + h));
    dl->AddLine(ImVec2(end.x - u, pos.y), ImVec2(end.x - u, end.y), theme::line(0.3f), u);
    dl->AddLine(ImVec2(end.x - u, pos.y), ImVec2(end.x - u, pos.y + 60 * u), theme::hi(), 2 * u);
    dl->PopClipRect();
  }
  if (t.id) {
    ImGui::Image(t.id, ImVec2(w, h));
  } else {
    const ImVec2 p = ImGui::GetCursorScreenPos();
    ImGui::GetWindowDrawList()->AddRectFilled(p, ImVec2(p.x + w, p.y + h), theme::glass(0.06f));
    ImGui::Dummy(ImVec2(w, h));
  }
  ImGui::Dummy(ImVec2(0, 8 * theme::unit()));  // 프레임 판 아래
  if (strip) ed_print_strip();
  else if (!game_.running() && screen_ == Screen::DeckEdit) {
    // 판본이 없어도 줄은 비워 둔다(효과 창이 위아래로 뛰지 않게)
    if (const int n = preview_cid_ ? db_.print_count(preview_cid_) : 0; n > 1) ImGui::TextDisabled(wxstr(1474), n - 1);
    else ImGui::NewLine();
  }
  if (ImGui::BeginTabBar("tabs")) {
    if (ImGui::BeginTabItem(wxstr(1473))) {
      draw_card_info();
      ImGui::EndTabItem();
    }
    // 로그·설정은 대전 중에만. 채팅은 아래 줄에 늘 떠 있다
    if (game_.running() && ImGui::BeginTabItem(wxstr(1472))) {
      draw_log();
      ImGui::EndTabItem();
    }
    if (game_.running() && ImGui::BeginTabItem(wxstr(1471))) {
      draw_settings();
      ImGui::EndTabItem();
    }
    // 덱 에디터에서도 화면·플레이어·소리 설정(메뉴로 나가지 않고)
    if (!game_.running() && screen_ == Screen::DeckEdit && ImGui::BeginTabItem(wxstr(1471))) {
      ImGui::BeginChild("settings");
      draw_display_settings();
      ImGui::EndChild();
      ImGui::EndTabItem();
    }
    ImGui::EndTabBar();
  }
  ImGui::End();
}

// 카드 정보의 칩(클래스·루리그 타입): 깎은 판. at은 첫 칩의 왼쪽 가운데, 줄이 넘치면 row_l부터 다음 줄.
// state 0 보통(강조색 테두리), 1 잃음(회색 + 취소선), 2 얻음(주황 테두리). 마지막 줄의 가운데 y를 돌려준다
float App::draw_chips(ImDrawList* dl, ImVec2 at, const std::vector<Chip>& chips, float row_l, float row_r) {
  const float u = theme::unit(), fs = ImGui::GetFontSize(), h = fs * 1.3f;
  float x = at.x, y = at.y;
  for (const Chip& c : chips) {
    const float w = ImGui::CalcTextSize(c.label.c_str()).x + 16 * u;
    if (x + w > row_r && x > row_l) {
      x = row_l;
      y += h + 4 * u;
    }
    const ImVec2 a(x, y - h / 2), b(x + w, y + h / 2);
    const ImU32 edge = c.state == 1 ? IM_COL32(115, 115, 128, 255) : c.state == 2 ? IM_COL32(255, 184, 77, 255) : theme::line(0.6f);
    const ImU32 fill = c.state == 1 ? IM_COL32(0, 0, 0, 0) : c.state == 2 ? IM_COL32(255, 184, 77, 56) : theme::glass(0.10f);
    const ImU32 text = c.state == 1 ? IM_COL32(115, 115, 128, 255) : IM_COL32(225, 230, 238, 255);
    theme::chamfer(dl, a, b, 5 * u, theme::bg(0.9f), 0);
    theme::chamfer(dl, a, b, 5 * u, fill, edge, 1.2f);
    dl->AddText(ImVec2(a.x + 8 * u, y - fs / 2), text, c.label.c_str());
    if (c.state == 1) dl->AddLine(ImVec2(a.x + 6 * u, y), ImVec2(b.x - 6 * u, y), text, 1.5f * u);
    x = b.x + 4 * u;
  }
  return y;
}

void App::draw_card_info() {
  if (!preview_cid_) {
    ImGui::TextDisabled(wxstr(1470));
    return;
  }
  ImGui::BeginChild("info");
  const auto t = game_.db().text_of(preview_cid_);
  wx::CardData d;
  game_.db().read(preview_cid_, d);
  ImGui::PushTextWrapPos(0.0f);
  ImDrawList* dl = ImGui::GetWindowDrawList();
  const float u = theme::unit(), fs = ImGui::GetFontSize();
  // 장 등에 있는 카드면 지금 값(효과 반영)을 인쇄 값과 비교해 보여 준다(유프로식):
  // 바뀐 값은 파랑, 얻은 클래스·루리그 타입은 주황, 잃은 것은 회색 취소선
  wx_card_info now{};
  const wx_card_state* st = nullptr;
  if (preview_handle_) {
    now = game_.card(viewer_, preview_handle_);
    if (now.known && now.cid == preview_cid_) st = game_.model(viewer_).state(preview_handle_);
    else now.known = 0;
  }
  const ImVec4 kChanged(0.45f, 0.75f, 1.0f, 1), kLost(0.45f, 0.45f, 0.5f, 1);
  const ImU32 dim = ImGui::GetColorU32(ImGuiCol_TextDisabled);
  const bool signi = d.type & (wx::TYPE_SIGNI | wx::TYPE_RESONA), lrig_card = d.type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG);
  const ImU32 changed_col = ImGui::GetColorU32(kChanged);
  // 인쇄 값과 지금 값: 바뀌었으면 지금 값을 파랑으로
  auto shown = [&](int printed, int cur) {
    const bool changed = now.known && cur != printed;
    return std::make_pair(std::to_string(changed ? cur : printed), changed ? changed_col : IM_COL32_WHITE);
  };
  // 이름 줄(유리 띠 + 왼쪽 강조 막대 + 아래 회로 선): 앞에 종류 태그, 오른쪽 끝에 색 아이콘(무색은 《無》),
  // 양면 카드면 색 아이콘 왼쪽에 면 바꾸기 버튼. 가드가 있으면 이름 바로 뒤에 공식 방패 아이콘(《ガードマーク》, 화면 전용 토큰.
  // 아이콘이 없으면 아래 정보 줄에 글자 「가드」)
  bool guard_shown = false;
  {
    static const struct {
      uint32_t bit;
      const char* label;
    } kTypes[] = {
        {wx::TYPE_LRIG, wxstr(1112)},   {wx::TYPE_ASSIST_LRIG, wxstr(1111)}, {wx::TYPE_ARTS, wxstr(1110)},
        {wx::TYPE_PIECE, wxstr(1109)},    {wx::TYPE_KEY, wxstr(1108)},                     {wx::TYPE_RESONA, wxstr(1107)},
        {wx::TYPE_SIGNI, wxstr(1106)},  {wx::TYPE_SPELL, wxstr(1105)},                 {wx::TYPE_CRAFT, wxstr(1467)},
        {wx::TYPE_TOKEN, wxstr(1401)},    {wx::TYPE_COIN, wxstr(1466)},                  {wx::TYPE_RELAY, wxstr(1465)},
    };
    static const std::pair<uint8_t, const char*> kColorIcons[] = {
        {wx::COLOR_WHITE, "《白》"}, {wx::COLOR_RED, "《赤》"},   {wx::COLOR_BLUE, "《青》"},
        {wx::COLOR_GREEN, "《緑》"}, {wx::COLOR_BLACK, "《黒》"},
    };
    std::string colors;
    for (const auto& [bit, icon] : kColorIcons)
      if (d.color & bit) colors += icon;
    if (!d.color) colors += "《無》";
    const wx::Cid back = game_.db().back_of(preview_cid_), front = game_.db().front_of(preview_cid_);
    const char* flip = back ? wxstr(1469) : front ? wxstr(1468) : nullptr;
    const float avail = ImGui::GetContentRegionAvail().x;
    const float nfs = fs * 1.1f, th = fs + 2 * u, pad = 5 * u;
    float tags_w = 0;
    for (const auto& k : kTypes)
      if (d.type & k.bit) tags_w += theme::tag_width(k.label, th) + 3 * u;
    const ImVec2 icons = rich_text_at(dl, ImVec2(0, 0), colors, FLT_MAX, 0, false);
    const float btn_w = flip ? ImGui::CalcTextSize(flip).x + ImGui::GetStyle().FramePadding.x * 2 : 0;
    const ImVec2 start = ImGui::GetCursorScreenPos(), a(start.x, start.y + 2 * u);
    const float left = a.x + 10 * u + tags_w + (tags_w > 0 ? 3 * u : 0);
    const float right = a.x + avail - 8 * u - icons.x - (flip ? btn_w + 6 * u : 0);
    const Texture* guard = nullptr;
    if (d.guard)
      if (const auto segs = icons_.split("《ガードマーク》"); segs.size() == 1 && !segs[0].image.empty())
        if (const Texture& g = tex_.path(segs[0].image); g.id) guard = &g;
    const float gsz = nfs * 1.15f;
    const std::string cid_text = show_cid_ ? "[" + std::to_string(preview_cid_) + "]" : std::string();
    const float cid_w = show_cid_ ? ImGui::CalcTextSize(cid_text.c_str()).x + 6 * u : 0;
    const float wrap = std::max(right - left - (guard ? gsz + 4 * u : 0) - cid_w, 40 * u);
    const ImVec2 ns = ImGui::GetFont()->CalcTextSizeA(nfs, FLT_MAX, wrap, t.name.c_str());
    const ImVec2 b(a.x + avail, a.y + std::max({ns.y, th, icons.y}) + pad * 2);
    theme::title_strip(dl, a, b);
    // 종류 태그는 이름 첫 줄 높이에 맞춘다
    float x = a.x + 10 * u;
    const float line_mid = a.y + pad + nfs / 2;
    for (const auto& k : kTypes)
      if (d.type & k.bit) x += theme::tag(dl, ImVec2(x, line_mid - th / 2), k.label, th) + 3 * u;
    theme::glow_text(dl, ImVec2(left, a.y + pad), nfs, IM_COL32_WHITE, t.name.c_str(), wrap);
    if (guard || show_cid_) {
      // 이름 마지막 줄의 끝(ImGui와 같은 줄바꿈으로 찾는다)
      ImFont* font = ImGui::GetFont();
      const char *line = t.name.c_str(), *end = line + t.name.size();
      float ly = a.y + pad;
      for (;;) {
        const char* brk = font->CalcWordWrapPositionA(nfs / font->FontSize, line, end, wrap);
        if (brk >= end || brk == line) break;
        line = brk;
        while (line < end && (*line == ' ' || *line == '\n')) ++line;
        ly += nfs;
      }
      float gx = left + font->CalcTextSizeA(nfs, FLT_MAX, 0, line, end).x + 4 * u;
      if (guard) {
        const float gy = ly + (nfs - gsz) / 2;
        dl->AddImage(guard->id, ImVec2(gx, gy), ImVec2(gx + gsz, gy + gsz));
        if (ImGui::IsMouseHoveringRect(ImVec2(gx, gy), ImVec2(gx + gsz, gy + gsz))) ImGui::SetTooltip("%s", wxstr(1036));
        guard_shown = true;
        gx += gsz + 4 * u;
      }
      if (show_cid_) dl->AddText(ImVec2(gx + 2 * u, ly + (nfs - fs) / 2), dim, cid_text.c_str());
    }
    const float ix = b.x - 8 * u - icons.x;
    rich_text_at(dl, ImVec2(ix, line_mid - icons.y / 2), colors, FLT_MAX, dim);
    // 양면 카드: 다른 면으로 바꿔 본다(뒷면은 덱 목록에 없으므로 여기서만 본다)
    if (flip) {
      ImGui::SetCursorScreenPos(ImVec2(ix - 6 * u - btn_w, line_mid - ImGui::GetFrameHeight() * 0.4f));
      if (small_button(flip)) preview_cid_ = back ? back : front;
    }
    ImGui::SetCursorScreenPos(start);
    ImGui::Dummy(ImVec2(avail, b.y - start.y + 4 * u));
  }
  // 한정 조건: 이름 바로 아래 주황 띠(덱을 짤 때 바로 눈에 띄게). 「한정」 + 루리그 타입들
  if (!d.limit_cond.empty()) {
    std::string head = wxstr(1458);  // 「한정 <」
    head = head.substr(0, head.find('<'));
    head.erase(head.find_last_not_of(' ') + 1);
    std::string names;
    for (uint32_t lt : d.limit_cond) names += (names.empty() ? "<" : "  <") + game_.db().lrig_type_name(lt) + ">";
    const ImVec2 a = ImGui::GetCursorScreenPos();
    const float avail = ImGui::GetContentRegionAvail().x, h = fs + 8 * u;
    const ImVec2 b(a.x + avail, a.y + h);
    dl->AddRectFilled(a, b, IM_COL32(255, 170, 60, 46));
    dl->AddRectFilled(a, ImVec2(a.x + 3 * u, b.y), IM_COL32(255, 176, 70, 255));
    dl->AddLine(ImVec2(a.x, b.y), b, IM_COL32(255, 176, 70, 110), u);
    theme::bold_text(dl, ImVec2(a.x + 10 * u, a.y + 4 * u), fs, IM_COL32(255, 196, 110, 255), head.c_str());
    theme::bold_text(dl, ImVec2(a.x + 18 * u + ImGui::CalcTextSize(head.c_str()).x, a.y + 4 * u), fs, IM_COL32_WHITE, names.c_str());
    ImGui::Dummy(ImVec2(avail, h + 2 * u));
  }
  // 사용 타이밍(아츠·피스·어시스트 루리그): 덱을 짤 때 방어용인지 알아보게 눈에 띄는 색으로
  if (d.timing) {
    std::string tm = wxstr(1464);
    if (d.timing & wx::TIMING_MAIN) tm += wxstr(1463);
    if (d.timing & wx::TIMING_ATTACK) tm += wxstr(1462);
    if (d.timing & wx::TIMING_CUTIN) tm += wxstr(1461);
    rich_text(tm, 0, IM_COL32(255, 215, 120, 255));
  }
  if (now.known && now.color != d.color) {
    std::string col = wxstr(1581);  // 지금 색(효과 반영)
    for (const auto& [bit, icon] : std::initializer_list<std::pair<uint8_t, const char*>>{
             {wx::COLOR_WHITE, "《白》"}, {wx::COLOR_RED, "《赤》"}, {wx::COLOR_BLUE, "《青》"}, {wx::COLOR_GREEN, "《緑》"}, {wx::COLOR_BLACK, "《黒》"}})
      if (now.color & bit) col += icon;
    if (!now.color) col += "《無》";
    rich_text(col, 0, ImGui::GetColorU32(kChanged));
  }
  // 숫자 줄: 「LV 3 | POW 8000」(루리그는 「LV 3 | LIMIT 7」). 머리글은 작은 회색, 숫자는 굵게, 사이는 회색 세로줄.
  // 클래스·루리그 타입 칩은 그 아래 줄(숫자 줄이 줄바꿈되지 않게). 칩이 많으면 칩째 다음 줄
  {
    // 인쇄된 것(지금 없으면 잃음) + 지금 더 가진 것(얻음)
    std::vector<Chip> chips;
    auto add_chips = [&](const std::vector<uint32_t>& printed, const uint32_t* cur, uint32_t n, bool lrig_type) {
      auto name = [&](uint32_t k) { return "<" + (lrig_type ? game_.db().lrig_type_name(k) : game_.db().class_name(k)) + ">"; };
      for (uint32_t k : printed) chips.push_back({name(k), !st || std::find(cur, cur + n, k) != cur + n ? 0 : 1});
      for (uint32_t i = 0; i < n; ++i)
        if (std::find(printed.begin(), printed.end(), cur[i]) == printed.end()) chips.push_back({name(cur[i]), 2});
    };
    add_chips(d.classes, st ? st->classes : nullptr, st ? std::min<uint32_t>(st->n_classes, 8) : 0, false);
    add_chips(d.lrig_types, st ? st->lrig_types : nullptr, st ? std::min<uint32_t>(st->n_lrig_types, 8) : 0, true);
    if (st && (st->flags & 4)) chips.push_back({wxstr(1580), 2});
    const ImVec2 p = ImGui::GetCursorScreenPos();
    const float row_end = p.x + ImGui::GetContentRegionAvail().x;
    float bottom = p.y;
    if (signi || lrig_card) {
      const float nfs = fs * 1.15f, lfs = fs * 0.88f, cy = p.y + nfs / 2 + 2 * u;
      ImFont* font = ImGui::GetFont();
      float x = p.x + 2 * u;
      // 바뀐 값은 숫자를 파랑으로
      auto pair = [&](const char* name, const std::pair<std::string, ImU32>& v) {
        if (x > p.x + 2 * u) {
          dl->AddLine(ImVec2(x, cy - nfs * 0.38f), ImVec2(x, cy + nfs * 0.38f), IM_COL32(120, 126, 138, 200), 1.2f * u);
          x += 10 * u;
        }
        theme::bold_text(dl, ImVec2(x, cy - lfs / 2 + u), lfs, dim, name);
        x += font->CalcTextSizeA(lfs, FLT_MAX, 0, name).x + 6 * u;
        theme::glow_text(dl, ImVec2(x, cy - nfs / 2), nfs, v.second, v.first.c_str());
        x += font->CalcTextSizeA(nfs, FLT_MAX, 0, v.first.c_str()).x + 10 * u;
      };
      pair("LV", shown(d.level, now.level));
      if (lrig_card) pair("LIMIT", shown(d.limit, now.limit));
      else pair("POW", shown(d.power, now.power));
      bottom = cy + nfs / 2 + 4 * u;
    }
    if (!chips.empty()) {
      const float half = fs * 0.65f;  // 칩 높이의 절반
      bottom = draw_chips(dl, ImVec2(p.x, bottom + half + u), chips, p.x, row_end) + half + 3 * u;
    }
    if (bottom > p.y) ImGui::Dummy(ImVec2(row_end - p.x, bottom - p.y));
  }
  const bool lrig = d.type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG);
  if (!d.cost_ena.empty() || (d.type & (wx::TYPE_LRIG | wx::TYPE_ASSIST_LRIG | wx::TYPE_ARTS | wx::TYPE_SPELL | wx::TYPE_PIECE)))
    cost_icons(lrig ? wxstr(1128) : wxstr(1048), d.cost_ena, d.color);
  if (d.cost_coin) rich_text(wxstr(1459) + std::to_string(d.cost_coin) + "》", 0, dim);
  // 그 밖의 표기: 한정·팀·코인 아이콘·가드
  std::string extra;
  for (const auto& tm : d.teams) extra += std::string(extra.empty() ? "" : "  ") + wxstr(1457) + tm;
  if (d.coin) extra += std::string(extra.empty() ? "" : "  ") + "《コインアイコン》×" + std::to_string(d.coin);
  if (d.guard && !guard_shown) extra += std::string(extra.empty() ? "" : "  ") + wxstr(1036);
  if (d.life_burst && t.life_burst.empty()) extra += std::string(extra.empty() ? "" : "  ") + "【ライフバースト】";
  if (!extra.empty()) rich_text(extra, 0, dim);
  if (now.known) {
    // 지금 상태(다운·동결·키워드 등)와 놓인 곳. 레벨·파워·리미트는 위 줄에 지금 값으로
    std::string cur = state_text(now);
    if (now.zone < game_.zones().size()) cur += "  [" + zone_label(game_.zones()[now.zone].name) + "]";
    ImGui::TextColored(ImVec4(0.55f, 0.8f, 1.0f, 1), wxstr(1456), cur.c_str());
  }
  // 능력·부여된 능력·라이프 버스트는 유리 박스(왼쪽 강조 선)
  const float text_w = ImGui::GetContentRegionAvail().x - 16 * u;
  if (!t.ability.empty()) {
    ImGui::Dummy(ImVec2(0, 2 * u));
    theme::begin_box();
    // 능력을 잃었으면: 모두 잃음은 문장 전체를 회색으로, 일부는 표시만
    if (st && (st->flags & 2)) {
      ImGui::TextColored(kLost, "%s", wxstr(1579));
      rich_text(t.ability, text_w, ImGui::GetColorU32(kLost));
    } else {
      if (st && (st->flags & 1)) ImGui::TextColored(kLost, "%s", wxstr(1578));
      rich_text(t.ability, text_w);
    }
    theme::end_box();
  }
  // 부여된 능력(「…を得る」): 인쇄 능력과 구별되게 색을 바꾸고, 부여한 카드를 밝힌다
  if (preview_handle_) {
    const wx_card_info c = game_.card(viewer_, preview_handle_);
    const auto& granted = game_.granted(viewer_, preview_handle_);
    if (c.known && c.cid == preview_cid_ && !granted.empty()) {
      ImGui::Dummy(ImVec2(0, 2 * u));
      theme::begin_box();
      ImGui::TextColored(ImVec4(1.0f, 0.72f, 0.3f, 1), wxstr(1455));
      for (const wx_granted_info& g : granted) {
        std::string text = g.desc ? game_.db().desc_text(g.desc) : std::string();
        if (text.empty()) {
          text = g.keyword == WX_KW_LANCER         ? wxstr(1454)
                 : g.keyword == WX_KW_S_LANCER     ? wxstr(1453)
                 : g.keyword == WX_KW_DOUBLE_CRUSH ? wxstr(1452)
                 : g.keyword == WX_KW_TRIPLE_CRUSH ? wxstr(1451)
                 : g.keyword == WX_KW_ASSASSIN     ? wxstr(1450)
                 : g.keyword == WX_KW_SHOOT        ? wxstr(1449)
                                                   : wxstr(1448);
        }
        rich_text(text, text_w, IM_COL32(255, 200, 120, 255));
        if (g.source_cid) ImGui::TextDisabled("  ← %s", game_.db().text_of(g.source_cid).name.c_str());
      }
      theme::end_box();
    }
    // 이 카드가 있는 존에 걸린 효과(「シグニゾーン１つを指定する」, 3.46): 카드가 아니라 존에 걸려 있다
    if (c.known && c.cid == preview_cid_ && c.zone < game_.model(viewer_).zones().size() &&
        !game_.model(viewer_).zone_effects(c.zone).empty()) {
      ImGui::Dummy(ImVec2(0, 2 * u));
      theme::begin_box();
      ImGui::TextColored(ImVec4(0.45f, 0.75f, 1.0f, 1), "%s", wxstr(1690));
      zone_effect_lines(c.zone, text_w);
      theme::end_box();
    }
  }
  if (!t.life_burst.empty()) {
    ImGui::Dummy(ImVec2(0, 2 * u));
    // 라이프 버스트: 검은 박스, 카드처럼 LB 아이콘 + 「：」 뒤에 문장
    theme::begin_box(theme::Box::Dark);
    rich_text("【ライフバースト】：" + t.life_burst, text_w);
    theme::end_box();
  }
  ImGui::PopTextWrapPos();
  ImGui::EndChild();
}

void App::zone_effect_lines(uint16_t z, float width) {
  for (const wx_granted_info& g : game_.model(viewer_).zone_effects(z)) {
    if (g.desc) rich_text(game_.db().desc_text(g.desc), width, IM_COL32(150, 200, 255, 255));
    if (g.source_cid) ImGui::TextDisabled("  ← %s", game_.db().text_of(g.source_cid).name.c_str());
  }
}

void App::draw_settings() {
  ImGui::Text(wxstr(1447), viewer_ + 1);
  if (ai_active()) {
    ImGui::SetNextItemWidth(ImGui::GetFontSize() * 8);
    ImGui::SliderFloat(wxstr(1446), &ai_delay_, 0.0f, 3.0f, "%.1f");
  }
  if (ai_spectating()) ImGui::Checkbox(wxstr(1445), &ai_paused_);
  if (ai_active()) {
    ImGui::Checkbox(wxstr(1444), &ai_explain_);
    if (ImGui::IsItemHovered()) ImGui::SetTooltip(wxstr(1443));
  }
  // AI와 대전 중에는 AI 시점(패)을 보지 않는다. 관전(양쪽 AI)이면 바꿔 볼 수 있다
  if ((!online() || game_.watching()) && (!ai_active() || ai_spectating()) && ImGui::Button(wxstr(1442))) {
    viewer_ = 1 - viewer_;
    picks_.clear();
    open_zone_ = -1;
    open_host_ = 0;
  }
  if (!online() && !ai_active()) ImGui::Checkbox(wxstr(1441), &follow_);
  ImGui::Checkbox(wxstr(1440), &auto_confirm_);
  ImGui::SetNextItemWidth(ImGui::GetFontSize() * 8);
  ImGui::Combo(wxstr(1439), &fx_mode_, wxstr(1437));
  ImGui::SetNextItemWidth(ImGui::GetFontSize() * 8);
  ImGui::Combo(wxstr(1438), &choice_mode_, wxstr(1437));
  if (!portrait()) ImGui::TextDisabled(wxstr(1436));  // 우클릭·Esc·더블클릭
  if (!online()) ImGui::Checkbox(wxstr(1435), &pass_screen_);
  ImGui::SeparatorText(wxstr(1434));
  draw_display_settings();
}

}  // namespace wxframe
