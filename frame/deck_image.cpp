// 덱 레시피 그림(PNG). 위 머리판에 대표 카드 + 덱 이름·포맷·장수 + 글 칸(덱 레시피 또는 직접 쓴 글),
// 그 아래 루리그 덱, 메인 덱(한 줄 10장, 정렬 버튼과 같은 순서). 바탕·판은 화면 테마(theme.h) 그대로.
// 화면 밖 텍스처에 ImGui 그리기 목록으로 그려서 읽어 낸다. 저장은 데이터 폴더의 deck_images/<덱 이름>.png
#include <SDL3/SDL.h>
#include <imgui.h>
#include <imgui_impl_sdlrenderer3.h>

#include <algorithm>
#include <cfloat>
#include <cstdio>
#include <cstring>
#include <filesystem>

#include "deck_editor.h"
#include "theme.h"
#include "view.h"

#include "strings.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include <stb_image_write.h>

namespace wxframe {

namespace {
constexpr float kCell = 180, kGap = 8, kPad = 40, kInset = 14;
constexpr int kPerRow = 10;

// 같은 카드를 묶은 (cid, 장수, 첫 장의 판본). 순서는 덱 그대로
struct Entry {
  wx::Cid cid;
  int count, print;
};
std::vector<Entry> group(const wxtest::DeckFile& d, bool lrig) {
  std::vector<Entry> out;
  const auto& cards = lrig ? d.lrig : d.main;
  for (size_t i = 0; i < cards.size(); ++i) {
    auto it = std::find_if(out.begin(), out.end(), [&](const Entry& e) { return e.cid == cards[i]; });
    if (it == out.end()) out.push_back({cards[i], 1, d.print_of(lrig, i)});
    else ++it->count;
  }
  return out;
}

// 그림에 쓸 대표 카드: 고른 것이 덱에 있으면 그것, 아니면 시작 센터, 그다음 루리그 덱 첫 장
wx::Cid pick_hero(const wxtest::DeckFile& d, wx::Cid want) {
  for (const auto* v : {&d.lrig, &d.main})
    if (want && std::find(v->begin(), v->end(), want) != v->end()) return want;
  return d.start_center ? d.start_center : !d.lrig.empty() ? d.lrig[0] : !d.main.empty() ? d.main[0] : 0;
}
}  // namespace

void App::ed_image_dialog() {
  if (!ImGui::BeginPopupModal("image", nullptr, ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoTitleBar)) return;
  wxtest::DeckFile d = ed_.deck;
  ed_order(d);
  ed_.img_hero = pick_hero(d, ed_.img_hero);

  ImGui::TextUnformatted(wxstr(1681));
  const float tw = px(64), th = tw * kRatio, gap = px(4);
  constexpr int kThumbs = 12;
  ImDrawList* dl = ImGui::GetWindowDrawList();
  int n = 0;
  for (bool lrig : {true, false})
    for (const Entry& e : group(d, lrig)) {
      if (n++ % kThumbs) ImGui::SameLine(0, gap);
      const ImVec2 a = ImGui::GetCursorScreenPos(), b(a.x + tw, a.y + th);
      ImGui::PushID(n);
      if (ImGui::InvisibleButton("h", ImVec2(tw, th))) ed_.img_hero = e.cid;
      ImGui::PopID();
      if (const Texture& t = tex_.card(e.cid, e.print); t.id) card_image(dl, t, a, b);
      else dl->AddRectFilled(a, b, IM_COL32(60, 66, 84, 255));
      if (e.cid == ed_.img_hero) dl->AddRect(ImVec2(a.x - 2, a.y - 2), ImVec2(b.x + 2, b.y + 2), theme::hi(), 0, 0, 5.0f);
      else if (ImGui::IsItemHovered()) dl->AddRect(a, b, theme::line(0.8f), 0, 0, 1.5f);
    }
  ImGui::Spacing();
  ImGui::TextUnformatted(wxstr(1680));
  ImGui::RadioButton(wxstr(1679), &ed_.img_text, 0);
  ImGui::SameLine();
  ImGui::RadioButton(wxstr(1678), &ed_.img_text, 1);
  ImGui::SameLine();
  ImGui::RadioButton(wxstr(1677), &ed_.img_text, 2);
  if (ed_.img_text == 2) ImGui::InputTextMultiline("##note", ed_.img_note, sizeof ed_.img_note, ImVec2(px(560), px(120)));
  ImGui::Spacing();
  if (ImGui::Button(wxstr(1082))) {
    std::string path;
    if (ed_export_image(path)) {
      ed_.message = path;
      SDL_OpenURL(reinterpret_cast<const char*>((u8"file:///" + std::filesystem::path(reinterpret_cast<const char8_t*>(path.c_str())).generic_u8string()).c_str()));
    } else {
      ed_.message = wxstr(1675);
    }
    ImGui::CloseCurrentPopup();
  }
  ImGui::SameLine();
  if (ImGui::Button(wxstr(1077))) ImGui::CloseCurrentPopup();
  ImGui::EndPopup();
}

bool App::ed_export_image(std::string& out_path) {
  wxtest::DeckFile d = ed_.deck;
  ed_order(d);
  const float ch = kCell * kRatio;
  const float W = kPad * 2 + kPerRow * kCell + (kPerRow - 1) * kGap;
  auto rows = [](size_t n) { return std::max<size_t>(1, (n + kPerRow - 1) / kPerRow); };
  auto grid_height = [&](size_t n) { return rows(n) * ch + (rows(n) - 1) * kGap; };
  const float strip = 40, hero_w = kCell * 1.3f, hero_h = hero_w * kRatio, between = 2 * kInset + 24;
  const float H = kPad + hero_h + between + strip + 12 + grid_height(d.lrig.size()) + between + strip + 12 +
                  grid_height(d.main.size()) + kPad;

  SDL_Renderer* r = tex_.renderer();
  SDL_Texture* target = SDL_CreateTexture(r, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_TARGET, static_cast<int>(W), static_cast<int>(H));
  if (!target) return false;

  ImDrawList dl(ImGui::GetDrawListSharedData());
  dl._ResetForNewFrame();
  dl.PushTextureID(ImGui::GetIO().Fonts->TexID);
  dl.PushClipRect(ImVec2(0, 0), ImVec2(W, H));
  ImFont* font = ImGui::GetFont();
  dl.AddRectFilled(ImVec2(0, 0), ImVec2(W, H), theme::bg());
  theme::circuit(&dl, ImVec2(0, 0), ImVec2(W, H), 7, 0.7f);

  auto card = [&](wx::Cid cid, int print, ImVec2 a, float w) {
    const ImVec2 b(a.x + w, a.y + w * kRatio);
    if (const Texture& t = tex_.card(cid, print); t.id) {
      card_image(&dl, t, a, b);
      return;
    }
    dl.AddRectFilled(a, b, IM_COL32(60, 66, 84, 255), 6);  // 그림이 아직 없으면 이름만
    if (const wxtest::CardEntry* e = db_.entry(cid))
      dl.AddText(font, 20, ImVec2(a.x + 6, a.y + 6), IM_COL32_WHITE, e->name.c_str(), nullptr, w - 12);
  };
  auto text = [&](float size, ImVec2 at, ImU32 col, const char* s, float wrap = 0) { dl.AddText(font, size, at, col, s, nullptr, wrap); };
  const ImU32 dim = IM_COL32(200, 204, 214, 255);

  // 머리판: 대표 카드 + 이름·포맷·장수 + 글 칸
  float y = kPad;
  theme::panel(&dl, ImVec2(kPad - kInset, y - kInset), ImVec2(W - kPad + kInset, y + hero_h + kInset), 1, 0.4f);
  if (const wx::Cid hero = pick_hero(d, ed_.img_hero)) {
    int print = 1;
    for (bool lrig : {false, true})  // 루리그 덱 쪽 판본이 이긴다
      for (const Entry& e : group(d, lrig))
        if (e.cid == hero) print = e.print;
    card(hero, print, ImVec2(kPad, y), hero_w);
    theme::brackets(&dl, ImVec2(kPad - 4, y - 4), ImVec2(kPad + hero_w + 4, y + hero_h + 4));
  }
  const float tx = kPad + hero_w + 36, name_w = 520;
  theme::glow_text(&dl, ImVec2(tx, y + 12), 60, IM_COL32_WHITE, ed_.name[0] ? ed_.name : "-", name_w);
  const float info_y = y + hero_h - 130;
  text(34, ImVec2(tx, info_y), theme::hi(), kFormatLabels[format_index(d.format)]);
  int lb = 0;
  for (wx::Cid c : d.main)
    if (const wxtest::CardEntry* e = db_.entry(c); e && e->life_burst) ++lb;
  char buf[256];
  std::snprintf(buf, sizeof buf, wxstr(1071), d.lrig.size());
  text(26, ImVec2(tx, info_y + 52), dim, buf);
  std::snprintf(buf, sizeof buf, wxstr(1069), d.main.size(), lb);
  text(26, ImVec2(tx, info_y + 88), dim, buf);

  // 글 칸: 덱 레시피는 「장수 이름」을 여러 단으로, 직접 쓴 글은 줄바꿈해서. 넘치면 글자를 줄인다
  const ImVec2 box_a(tx + name_w + 24, y), box_b(W - kPad, y + hero_h);
  if (ed_.img_text) {
    theme::chamfer(&dl, box_a, box_b, 12, theme::bg(0.75f), theme::line(0.45f));
    const ImVec2 in_a(box_a.x + 18, box_a.y + 14), in_b(box_b.x - 18, box_b.y - 14);
    const float iw = in_b.x - in_a.x, ih = in_b.y - in_a.y;
    if (ed_.img_text == 2) {
      float fs = 30;
      while (fs > 12 && font->CalcTextSizeA(fs, FLT_MAX, iw, ed_.img_note).y > ih) fs -= 1;
      text(fs, in_a, IM_COL32_WHITE, ed_.img_note, iw);
    } else {
      std::vector<std::pair<std::string, std::string>> lines;  // (장수, 이름). 빈 줄은 루리그 덱과 메인 덱 사이
      for (bool lrig : {true, false}) {
        if (!lrig && !lines.empty()) lines.emplace_back("", "");
        for (const Entry& e : group(d, lrig)) {
          const wxtest::CardEntry* c = db_.entry(e.cid);
          lines.emplace_back(std::to_string(e.count), c ? c->name : "?");
        }
      }
      float fs = 26, num_w = 0, col_w = 0;
      size_t per_col = 1;
      for (; fs > 11; fs -= 1) {
        per_col = std::max<size_t>(1, static_cast<size_t>(ih / (fs * 1.3f)));
        num_w = font->CalcTextSizeA(fs, FLT_MAX, 0, "0").x * 2 + fs * 0.5f;
        float name_max = 0;
        for (const auto& [num, s] : lines) name_max = std::max(name_max, font->CalcTextSizeA(fs, FLT_MAX, 0, s.c_str()).x);
        col_w = num_w + name_max + fs * 1.5f;
        const size_t cols = (lines.size() + per_col - 1) / per_col;
        if (cols * col_w <= iw) break;
      }
      for (size_t i = 0; i < lines.size(); ++i) {
        const ImVec2 at(in_a.x + (i / per_col) * col_w, in_a.y + (i % per_col) * fs * 1.3f);
        if (at.x + col_w > in_b.x + fs * 1.5f) break;  // 가장 작은 글자로도 넘치면 나머지는 버린다
        text(fs, at, theme::hi(), lines[i].first.c_str());
        text(fs, ImVec2(at.x + num_w, at.y), IM_COL32_WHITE, lines[i].second.c_str());
      }
    }
  }
  y += hero_h + between;

  // 루리그 덱·메인 덱: 판 + 제목 줄 + 카드
  auto section = [&](const char* title, bool lrig, unsigned seed) {
    const auto& cards = lrig ? d.lrig : d.main;
    const float gh = grid_height(cards.size());
    theme::panel(&dl, ImVec2(kPad - kInset, y - kInset), ImVec2(W - kPad + kInset, y + strip + 12 + gh + kInset), seed, 0.25f);
    theme::title_strip(&dl, ImVec2(kPad, y), ImVec2(W - kPad, y + strip));
    text(28, ImVec2(kPad + 14, y + (strip - 28) / 2), IM_COL32_WHITE, title);
    const float gy = y + strip + 12;
    for (size_t i = 0; i < cards.size(); ++i)
      card(cards[i], d.print_of(lrig, i), ImVec2(kPad + (i % kPerRow) * (kCell + kGap), gy + (i / kPerRow) * (ch + kGap)), kCell);
    y = gy + gh + between;
  };
  std::snprintf(buf, sizeof buf, wxstr(1071), d.lrig.size());
  section(buf, true, 2);
  std::snprintf(buf, sizeof buf, wxstr(1069), d.main.size(), lb);
  section(buf, false, 3);

  // 그리기 목록 하나짜리 ImDrawData로 백엔드에 넘긴다
  ImDrawData dd;
  dd.Valid = true;
  dd.CmdListsCount = 1;
  dd.CmdLists.push_back(&dl);
  dd.TotalVtxCount = dl.VtxBuffer.Size;
  dd.TotalIdxCount = dl.IdxBuffer.Size;
  dd.DisplayPos = ImVec2(0, 0);
  dd.DisplaySize = ImVec2(W, H);
  dd.FramebufferScale = ImVec2(1, 1);

  SDL_Texture* old_target = SDL_GetRenderTarget(r);
  SDL_SetRenderTarget(r, target);
  ImGui_ImplSDLRenderer3_RenderDrawData(&dd, r);
  SDL_Surface* shot = SDL_RenderReadPixels(r, nullptr);
  SDL_SetRenderTarget(r, old_target);
  SDL_DestroyTexture(target);
  if (!shot) return false;
  SDL_Surface* rgba = SDL_ConvertSurface(shot, SDL_PIXELFORMAT_RGBA32);
  SDL_DestroySurface(shot);
  if (!rgba) return false;

  namespace fs = std::filesystem;
  std::error_code ec;
  const fs::path dir = fs::path(wxtest::data_dir()) / "deck_images";
  fs::create_directories(dir, ec);
  std::string stem = ed_.name[0] ? ed_.name : "deck";
  for (char& c : stem)
    if (std::string_view("\\/:*?\"<>|").find(c) != std::string_view::npos) c = '_';
  const fs::path file = dir / fs::path(reinterpret_cast<const char8_t*>((stem + ".png").c_str()));
  // stbi_write_png는 fopen이라 Windows에서 한글 경로가 깨진다: 메모리에 만들어 직접 쓴다
  int len = 0;
  unsigned char* png = stbi_write_png_to_mem(static_cast<unsigned char*>(rgba->pixels), rgba->pitch, rgba->w, rgba->h, 4, &len);
  SDL_DestroySurface(rgba);
  if (!png) return false;
  bool ok = false;
  if (SDL_IOStream* io = SDL_IOFromFile(reinterpret_cast<const char*>(file.u8string().c_str()), "wb")) {
    ok = SDL_WriteIO(io, png, static_cast<size_t>(len)) == static_cast<size_t>(len);
    ok = SDL_CloseIO(io) && ok;
  }
  STBIW_FREE(png);
  out_path = reinterpret_cast<const char*>(file.u8string().c_str());
  return ok;
}

std::string App::ed_recipe_text() {
  wxtest::DeckFile d = ed_.deck;
  ed_order(d);
  int lb = 0;
  for (wx::Cid c : d.main)
    if (const wxtest::CardEntry* e = db_.entry(c); e && e->life_burst) ++lb;
  std::string out = std::string(ed_.name) + "\n" + kFormatLabels[format_index(d.format)] + "\n";
  char buf[256];
  for (bool lrig : {true, false}) {
    if (lrig) std::snprintf(buf, sizeof buf, wxstr(1071), d.lrig.size());
    else std::snprintf(buf, sizeof buf, wxstr(1069), d.main.size(), lb);
    out += std::string("\n[") + buf + "]\n";
    for (const Entry& e : group(d, lrig)) {
      const wxtest::CardEntry* c = db_.entry(e.cid);
      out += std::to_string(e.count) + " " + (c ? c->name : "?") + "\n";
    }
  }
  return out;
}

void App::ed_export_file() {
  // 대화 상자는 다른 스레드에서 답할 수 있다: 덱 사본을 넘기고, 결과 글은 메인 스레드에서 쓴다
  struct Job {
    App* app;
    wxtest::DeckFile deck;
    std::string msg;
  };
  auto* job = new Job{this, ed_.deck, {}};
  job->deck.name = ed_.name;
  std::string stem = ed_.name;
  for (char& c : stem)
    if (std::strchr("\\/:*?\"<>|", c)) c = '_';
  static const SDL_DialogFileFilter filter{"JSON", "json"};
  SDL_ShowSaveFileDialog(
      [](void* ud, const char* const* list, int) {
        auto* j = static_cast<Job*>(ud);
        if (list && list[0]) {
          std::string path = list[0], err;
          if (std::filesystem::path(reinterpret_cast<const char8_t*>(path.c_str())).extension().empty()) path += ".json";
          j->msg = wxtest::save_deck(path, j->deck, err) ? wxstr(1689) + path : wxstr(1095) + err;
        }
        SDL_RunOnMainThread([](void* ud2) {
          auto* j2 = static_cast<Job*>(ud2);
          if (!j2->msg.empty()) j2->app->ed_.message = j2->msg;
          delete j2;
        }, j, false);
      },
      job, SDL_GetRenderWindow(tex_.renderer()), &filter, 1, (stem.empty() ? "deck" : stem + ".json").c_str());
}

}  // namespace wxframe
