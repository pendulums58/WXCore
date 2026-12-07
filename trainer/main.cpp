// AI 학습 앱(wx_trainer): SDL3 창 + Dear ImGui. 프레임과 따로 띄운다(설계 docs/ai-tools.md 1절)
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>
#include <imgui.h>
#include <imgui_impl_sdl3.h>
#include <imgui_impl_sdlrenderer3.h>

#include <cstdio>
#include <filesystem>
#include <string>

#include "app.h"
#include "card_db.h"

namespace {

// 한국어 글꼴 + 덱 이름에 나오는 일본어(프레임과 같은 Windows 기본 글꼴)
void load_fonts(ImGuiIO& io, float size) {
  const char* jp[] = {"C:/Windows/Fonts/meiryo.ttc", "C:/Windows/Fonts/YuGothM.ttc", "C:/Windows/Fonts/msgothic.ttc"};
  const char* ko[] = {"C:/Windows/Fonts/malgun.ttf", "C:/Windows/Fonts/gulim.ttc"};
  ImFont* base = nullptr;
  for (const char* f : ko)
    if (std::filesystem::exists(f)) {
      base = io.Fonts->AddFontFromFileTTF(f, size, nullptr, io.Fonts->GetGlyphRangesKorean());
      break;
    }
  if (!base) {
    io.Fonts->AddFontDefault();
    return;
  }
  ImFontConfig merge;
  merge.MergeMode = true;
  for (const char* f : jp)
    if (std::filesystem::exists(f)) {
      io.Fonts->AddFontFromFileTTF(f, size, &merge, io.Fonts->GetGlyphRangesJapanese());
      break;
    }
}

}  // namespace

int main(int argc, char** argv) {
  if (!SDL_Init(SDL_INIT_VIDEO)) {
    std::fprintf(stderr, "SDL_Init: %s\n", SDL_GetError());
    return 1;
  }
  SDL_WindowFlags flags = SDL_WINDOW_RESIZABLE | SDL_WINDOW_HIGH_PIXEL_DENSITY;
  std::string shot;  // --shot <파일.bmp>: 몇 프레임 그린 뒤 화면을 저장하고 끝낸다(화면 확인용)
  for (int i = 1; i + 1 < argc; ++i)
    if (std::string(argv[i]) == "--shot") shot = argv[i + 1], flags |= SDL_WINDOW_HIDDEN;
  SDL_Window* window = SDL_CreateWindow("WIXOSS AI 학습", 1360, 900, flags);
  SDL_Renderer* renderer = window ? SDL_CreateRenderer(window, nullptr) : nullptr;
  if (!renderer) {
    std::fprintf(stderr, "창/렌더러: %s\n", SDL_GetError());
    return 1;
  }
  SDL_SetRenderVSync(renderer, 1);
  SDL_SetWindowMinimumSize(window, 1024, 700);

  IMGUI_CHECKVERSION();
  ImGui::CreateContext();
  ImGuiIO& io = ImGui::GetIO();
  io.IniFilename = nullptr;
  const float scale = SDL_GetWindowDisplayScale(window);
  load_fonts(io, 17.0f * (scale > 0 ? scale : 1.0f));
  ImGui::StyleColorsDark();
  ImGui::GetStyle().ScaleAllSizes(scale > 0 ? scale : 1.0f);
  ImGui_ImplSDL3_InitForSDLRenderer(window, renderer);
  ImGui_ImplSDLRenderer3_Init(renderer);

  {
    wxtrainer::App app(wxtest::data_dir());
    bool done = false;
    int frames = 0, shot_at = 10;  // --shot-at N: N프레임째에 저장. 0이면 학습이 끝난 뒤
    std::string kind;
    int units = 0, games = 0;
    bool start = false;
    for (int i = 1; i < argc; ++i) {
      const std::string a = argv[i];
      if (a == "--kind" && i + 1 < argc) kind = argv[++i];
      if (a == "--units" && i + 1 < argc) units = std::stoi(argv[++i]);
      if (a == "--games" && i + 1 < argc) games = std::stoi(argv[++i]);
      if (a == "--shot-at" && i + 1 < argc) shot_at = std::stoi(argv[++i]);
      if (a == "--start") start = true;
    }
    if (!kind.empty()) app.dev_set(kind, units, games);
    if (start) app.dev_start();
    while (!done) {
      SDL_Event e;
      while (SDL_PollEvent(&e)) {
        ImGui_ImplSDL3_ProcessEvent(&e);
        if (e.type == SDL_EVENT_QUIT || (e.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED && e.window.windowID == SDL_GetWindowID(window)))
          done = app.can_quit();
      }
      if (app.quit_requested()) done = true;
      if (SDL_GetWindowFlags(window) & SDL_WINDOW_MINIMIZED) {
        SDL_Delay(50);
        app.draw_hidden();
        continue;
      }
      ImGui_ImplSDLRenderer3_NewFrame();
      ImGui_ImplSDL3_NewFrame();
      ImGui::NewFrame();
      app.draw();
      ImGui::Render();
      SDL_SetRenderScale(renderer, io.DisplayFramebufferScale.x, io.DisplayFramebufferScale.y);
      SDL_SetRenderDrawColor(renderer, 24, 26, 32, 255);
      SDL_RenderClear(renderer);
      ImGui_ImplSDLRenderer3_RenderDrawData(ImGui::GetDrawData(), renderer);
      ++frames;
      if (!shot.empty() && (shot_at > 0 ? frames == shot_at : frames > 10 && !app.busy())) {
        if (SDL_Surface* s = SDL_RenderReadPixels(renderer, nullptr)) {
          SDL_SaveBMP(s, shot.c_str());
          SDL_DestroySurface(s);
        }
        done = true;
      }
      SDL_RenderPresent(renderer);
    }
  }

  ImGui_ImplSDLRenderer3_Shutdown();
  ImGui_ImplSDL3_Shutdown();
  ImGui::DestroyContext();
  SDL_DestroyRenderer(renderer);
  SDL_DestroyWindow(window);
  SDL_Quit();
  return 0;
}
