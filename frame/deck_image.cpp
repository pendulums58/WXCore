// 덱 레시피 그림(PNG). 위에 대표 카드(시작 센터 루리그) + 덱 이름·포맷, 그 아래 루리그 덱, 메인 덱(한 줄 10장).
// 화면 밖 텍스처에 ImGui 그리기 목록으로 그려서 읽어 낸다. 저장은 데이터 폴더의 deck_images/<덱 이름>.png
#include <SDL3/SDL.h>
#include <imgui.h>
#include <imgui_impl_sdlrenderer3.h>

#include <algorithm>
#include <cfloat>
#include <cstdio>
#include <filesystem>

#include "deck_editor.h"
#include "view.h"

#define STB_IMAGE_WRITE_IMPLEMENTATION
#include <stb_image_write.h>

namespace wxframe {

namespace {
constexpr float kCell = 180, kGap = 8, kPad = 28;
constexpr int kPerRow = 10;
}  // namespace

bool App::ed_export_image(std::string& out_path) {
  const wxtest::DeckFile& d = ed_.deck;
  const float ch = kCell * kRatio;
  const float W = kPad * 2 + kPerRow * kCell + (kPerRow - 1) * kGap;
  auto rows = [](size_t n) { return std::max<size_t>(1, (n + kPerRow - 1) / kPerRow); };
  const float label = 40, hero_w = kCell * 1.3f, hero_h = hero_w * kRatio;
  auto grid_height = [&](size_t n) { return rows(n) * ch + (rows(n) - 1) * kGap; };
  const float grid_h = grid_height(d.lrig.size()), main_h = grid_height(d.main.size());
  const float H = kPad + hero_h + kPad + label + grid_h + kPad + label + main_h + kPad;

  SDL_Renderer* r = tex_.renderer();
  SDL_Texture* target = SDL_CreateTexture(r, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_TARGET, static_cast<int>(W), static_cast<int>(H));
  if (!target) return false;

  ImDrawList dl(ImGui::GetDrawListSharedData());
  dl._ResetForNewFrame();
  dl.PushTextureID(ImGui::GetIO().Fonts->TexID);
  dl.PushClipRect(ImVec2(0, 0), ImVec2(W, H));
  dl.AddRectFilled(ImVec2(0, 0), ImVec2(W, H), IM_COL32(24, 27, 36, 255));
  ImFont* font = ImGui::GetFont();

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
  auto grid = [&](const std::vector<wx::Cid>& cards, bool lrig, float y) {
    for (size_t i = 0; i < cards.size(); ++i)
      card(cards[i], d.print_of(lrig, i), ImVec2(kPad + (i % kPerRow) * (kCell + kGap), y + (i / kPerRow) * (ch + kGap)), kCell);
  };
  auto text = [&](float size, ImVec2 at, ImU32 col, const std::string& s) { dl.AddText(font, size, at, col, s.c_str()); };

  // 머리: 대표 카드 + 이름·포맷·장수
  const wx::Cid hero = d.start_center ? d.start_center : !d.lrig.empty() ? d.lrig[0] : !d.main.empty() ? d.main[0] : 0;
  float y = kPad;
  const auto at = std::find(d.lrig.begin(), d.lrig.end(), hero);
  const int hero_print = at != d.lrig.end() ? d.print_of(true, at - d.lrig.begin()) : d.main.empty() ? 1 : d.print_of(false, 0);
  if (hero) card(hero, hero_print, ImVec2(kPad, y), hero_w);
  const float tx = kPad + hero_w + kPad * 1.5f;
  text(64, ImVec2(tx, y + 20), IM_COL32_WHITE, ed_.name[0] ? ed_.name : "-");
  text(36, ImVec2(tx, y + 110), IM_COL32(150, 190, 255, 255), kFormatLabels[format_index(d.format)]);
  int lb = 0;
  for (wx::Cid c : d.main)
    if (const wxtest::CardEntry* e = db_.entry(c); e && e->life_burst) ++lb;
  char buf[256];
  std::snprintf(buf, sizeof buf, wxstr(1071), d.lrig.size());
  text(28, ImVec2(tx, y + 170), IM_COL32(200, 200, 210, 255), buf);
  std::snprintf(buf, sizeof buf, wxstr(1069), d.main.size(), lb);
  text(28, ImVec2(tx, y + 210), IM_COL32(200, 200, 210, 255), buf);
  y += hero_h + kPad;

  text(30, ImVec2(kPad, y + 2), IM_COL32(230, 230, 240, 255), wxstr(1186));
  grid(d.lrig, true, y + label);
  y += label + grid_h + kPad;
  std::snprintf(buf, sizeof buf, wxstr(1069), d.main.size(), lb);
  text(30, ImVec2(kPad, y + 2), IM_COL32(230, 230, 240, 255), buf);
  grid(d.main, false, y + label);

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

}  // namespace wxframe
