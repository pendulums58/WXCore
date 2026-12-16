// 최소 프레임: SDL3 창 + Dear ImGui(SDL 렌더러). 핫시트로 두 사람이 번갈아 한다.
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>
#include <imgui.h>
#include <imgui_impl_sdl3.h>
#include <imgui_impl_sdlrenderer3.h>

#include <algorithm>
#include <cstdio>
#include <filesystem>
#include <sstream>
#include <string>
#include <vector>

#include "card_db.h"
#include "core_loader.h"
#include "theme.h"
#include "view.h"

#include "strings.h"
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#endif

namespace {

// 카드 텍스트가 일본어·한국어라 Windows 기본 글꼴을 합친다: 한국어 → 일본어 → 기호(Segoe UI Symbol) 순서로,
// 앞 글꼴에 없는 글자만 뒤 글꼴에서 채운다(ImGui merge는 이미 있는 글자를 덮지 않는다).
// 담는 글자: 한국어·일본어 기본 범위 + 기호 블록 + 카드 DB에 실제로 쓰인 글자(text). 일본어 기본 범위의 한자는
// 상용 2999자뿐이고 기호 블록도 일부만 넣었어서 드문 한자·≡·Ⅳ·Ω·❤ 같은 글자가 깨졌다
void load_fonts(ImGuiIO& io, float size, const std::string& text) {
  io.Fonts->Clear();
  static ImVector<ImWchar> ranges;  // 글꼴을 다 만들 때까지 살아 있어야 한다
  ranges.clear();
  ImFontGlyphRangesBuilder builder;
  builder.AddRanges(io.Fonts->GetGlyphRangesKorean());
  builder.AddRanges(io.Fonts->GetGlyphRangesJapanese());
  // 그리스 문자, 일반 구두점, 글자 모양 기호·로마 숫자, 화살표·수학 기호·기술 기호, 원 숫자·도형·기타 기호·딩뱃
  static const ImWchar symbols[] = {0x0370, 0x03FF, 0x2010, 0x205F, 0x2100, 0x218F, 0x2190, 0x23FF, 0x2460, 0x27BF, 0};
  builder.AddRanges(symbols);
  // 이체자 선택자(❤︎의 U+FE0E 등)는 글꼴에 없어 「?」로 나온다. 담지 않고 폭 0 빈 글자로 둔다(아래)
  std::string clean = text;
  for (const char* vs : {"\xEF\xB8\x8E", "\xEF\xB8\x8F"})
    for (size_t at; (at = clean.find(vs)) != std::string::npos;) clean.erase(at, 3);
  builder.AddText(clean.c_str(), clean.c_str() + clean.size());
  builder.BuildRanges(&ranges);

#ifdef __ANDROID__
  // 안드로이드: Noto Sans CJK 한 파일에 일본어(0번)·한국어(1번) 글꼴이 같이 있고 서로의 글자도 다 담고 있다.
  // 화면 언어의 글꼴 하나만 쓴다. 안드로이드 15쯤부터 Noto는 가변 글꼴(CFF2)이라 ImGui(stb_truetype)가 못 읽는다.
  // 삼성 폰의 SECCJK(면 순서가 같다)를 먼저 보고, 만들어 봐서(Build) 되는 것을 쓴다.
  // shortcut: 둘 다 못 읽는 폰(삼성이 아닌 안드로이드 15 이상)은 영문 기본 글꼴만 나온다, 그런 폰이 나오면 글꼴을 APK에 넣는다
  for (const char* cjk : {"/system/fonts/SECCJK-Regular.ttc", "/system/fonts/NotoSansCJK-Regular.ttc"}) {
    if (!std::filesystem::exists(cjk)) continue;
    io.Fonts->Clear();
    ImFontConfig face;
    face.FontNo = wxstr_language() == "ja" ? 0 : 1;
    ImFont* base = io.Fonts->AddFontFromFileTTF(cjk, size, &face, ranges.Data);
    if (!base) continue;
    ImFontConfig more;
    more.MergeMode = true;
    // 삼성의 SECCJK에는 한글이 없다(한글은 OneUISansKR에 있다)
    for (const char* f : {"/system/fonts/OneUISansKR-VF.ttf", "/system/fonts/NotoSansSymbols-Regular-Subsetted.ttf"})
      if (std::filesystem::exists(f)) io.Fonts->AddFontFromFileTTF(f, size, &more, ranges.Data);
    for (ImWchar vs : {ImWchar(0xFE0E), ImWchar(0xFE0F)}) io.Fonts->AddCustomRectFontGlyph(base, vs, 1, 1, 0);
    if (io.Fonts->Build()) return;
  }
  io.Fonts->Clear();
  io.Fonts->AddFontDefault();
  return;
#endif
  const char* ko[] = {"C:/Windows/Fonts/malgun.ttf", "C:/Windows/Fonts/gulim.ttc"};
  const char* jp[] = {"C:/Windows/Fonts/meiryo.ttc", "C:/Windows/Fonts/YuGothM.ttc", "C:/Windows/Fonts/msgothic.ttc"};
  // 일본어 화면이면 일본어 글꼴을 먼저(맑은 고딕의 가나는 폭이 넓어 글자 사이가 벌어져 보인다)
  std::vector<const char*> first(std::begin(ko), std::end(ko)), second(std::begin(jp), std::end(jp));
  if (wxstr_language() == "ja") std::swap(first, second);
  ImFont* base = nullptr;
  for (const char* f : first)
    if (std::filesystem::exists(f)) {
      base = io.Fonts->AddFontFromFileTTF(f, size, nullptr, ranges.Data);
      break;
    }
  if (!base) {
    io.Fonts->AddFontDefault();
    return;
  }
  ImFontConfig merge;
  merge.MergeMode = true;
  for (const char* f : second)
    if (std::filesystem::exists(f)) {
      io.Fonts->AddFontFromFileTTF(f, size, &merge, ranges.Data);
      break;
    }
  if (const char* f = "C:/Windows/Fonts/seguisym.ttf"; std::filesystem::exists(f)) io.Fonts->AddFontFromFileTTF(f, size, &merge, ranges.Data);
  for (ImWchar vs : {ImWchar(0xFE0E), ImWchar(0xFE0F)}) io.Fonts->AddCustomRectFontGlyph(base, vs, 1, 1, 0);
}

}  // namespace

int main(int argc, char** argv) {
#ifdef __ANDROID__
  // OpenSSL(curl·libgit2)은 안드로이드의 인증서 저장소를 읽지 못한다. data.zip에 넣은 cacert.pem을 쓴다
  setenv("SSL_CERT_FILE", (wxtest::data_dir() + "/cacert.pem").c_str(), 1);
  // 초대 코드·토큰은 다른 앱이 못 읽는 내부 저장소에(auth.cpp)
  setenv("WX_TOKEN_FILE", (std::string(SDL_GetAndroidInternalStoragePath()) + "/tokens").c_str(), 1);
#endif
#ifdef _WIN32
  // 예전 이름(wx_frame.exe)으로 켜졌으면 옆의 batoru_path.exe를 띄우고 끝낸다. 예전 클라이언트는 업데이트 뒤
  // 자기 이름으로 다시 켠다. 0.15.5부터 배포 zip에는 wx_frame.exe를 넣지 않는다(이미 받아 둔 파일이 있으면 이 길로 넘어간다)
  {
    wchar_t self[MAX_PATH];
    const DWORD n = GetModuleFileNameW(nullptr, self, MAX_PATH);
    const std::filesystem::path me(std::wstring(self, n));
    const std::filesystem::path next = me.parent_path() / L"batoru_path.exe";
    std::error_code ec;
    if (_wcsicmp(me.filename().c_str(), L"wx_frame.exe") == 0 && std::filesystem::exists(next, ec)) {
      // 명령줄에서 첫 토큰(예전 exe 경로)만 바꾼다
      const std::wstring line = GetCommandLineW();
      size_t at = 0;
      if (!line.empty() && line[0] == L'"') at = line.find(L'"', 1) == std::wstring::npos ? line.size() : line.find(L'"', 1) + 1;
      else at = line.find(L' ') == std::wstring::npos ? line.size() : line.find(L' ');
      std::wstring cmd = L"\"" + next.wstring() + L"\"" + line.substr(at);
      STARTUPINFOW si{};
      si.cb = sizeof si;
      PROCESS_INFORMATION pi{};
      const std::wstring dir = me.parent_path().wstring();
      if (CreateProcessW(next.c_str(), cmd.data(), nullptr, nullptr, FALSE, 0, nullptr, dir.c_str(), &si, &pi)) {
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
        return 0;
      }
    }
  }
#endif
  if (!SDL_Init(SDL_INIT_VIDEO)) {
    std::fprintf(stderr, "SDL_Init: %s\n", SDL_GetError());
    return 1;
  }
  SDL_WindowFlags flags = SDL_WINDOW_RESIZABLE | SDL_WINDOW_HIGH_PIXEL_DENSITY;
#ifdef __ANDROID__
  flags |= SDL_WINDOW_FULLSCREEN;  // 상태 표시줄을 가린다
  // 세로 고정(덱 편집만 가로, 아래 루프). 크기를 바꿀 수 있는 창이면 SDL이 매니페스트의 방향을 「아무 방향」으로 덮어쓴다
  SDL_SetHint(SDL_HINT_ORIENTATIONS, "Portrait");
#endif
  int win_w = 1600, win_h = 960;
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    if (a == "--shot") flags |= SDL_WINDOW_HIDDEN;  // 저장만 하므로 창을 띄우지 않는다
    if (a == "--size" && i + 1 < argc) std::sscanf(argv[i + 1], "%dx%d", &win_w, &win_h);  // 창 크기 확인용
  }
  SDL_Window* window = SDL_CreateWindow(wxstr(1316), win_w, win_h, flags);
  SDL_Renderer* renderer = window ? SDL_CreateRenderer(window, nullptr) : nullptr;
  if (!renderer) {
    std::fprintf(stderr, wxstr(1315), SDL_GetError());
    return 1;
  }
  SDL_SetRenderVSync(renderer, 1);
  if (win_w >= win_h) SDL_SetWindowMinimumSize(window, 1024, 640);  // 이보다 작으면 장 글자가 겹친다

  // 코어 DLL: 저장소 코어가 버전이 맞으면 그것, 아니면 동봉 코어
  wxframe::CoreInfo core;
  std::string core_err;
  if (!wxframe::load_core(core, core_err)) {
    SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, wxstr(1314), core_err.c_str(), window);
    return 1;
  }

  IMGUI_CHECKVERSION();
  ImGui::CreateContext();
  ImGuiIO& io = ImGui::GetIO();
  io.IniFilename = nullptr;
  float scale = SDL_GetWindowDisplayScale(window);
#ifdef __ANDROID__
  {
    // 폰은 밀도대로 키우면 화면이 최소 크기(1024x640)보다 좁아진다. 그만큼이 들어가게 배율을 낮춘다
    int pw = 0, ph = 0;
    SDL_GetWindowSizeInPixels(window, &pw, &ph);
    scale = std::min({scale, std::max(pw, ph) / 1024.0f, std::min(pw, ph) / 640.0f});
  }
#endif
  for (int i = 1; i + 1 < argc; ++i)  // --scale: 폰 배율로 그려 본다(--size 1080x2340 --scale 1.6875, 화면 확인용)
    if (std::string(argv[i]) == "--scale") scale = std::stof(argv[i + 1]);
  const float font_size = 17.0f * (scale > 0 ? scale : 1.0f);  // 글꼴은 App이 카드 DB를 연 뒤에 만든다(DB에 쓰인 글자를 담는다)
  ImGui::StyleColorsDark();
  wxframe::theme::init_style();  // 유리판 + 회로 테마(theme.h). 프리셋은 설정을 읽을 때 다시 칠한다
  ImGui::GetStyle().ScaleAllSizes(scale > 0 ? scale : 1.0f);
  ImGui_ImplSDL3_InitForSDLRenderer(window, renderer);
  ImGui_ImplSDLRenderer3_Init(renderer);

  {  // 텍스처는 렌더러보다 먼저 지운다
    wxframe::Textures textures(renderer);
    wxframe::App app(textures);
    load_fonts(io, font_size, app.font_text());
#ifdef __ANDROID__
    io.Fonts->Build();
    SDL_Log("renderer %s max_texture %d atlas %dx%d font %.1f", SDL_GetRendererName(renderer),
            (int)SDL_GetNumberProperty(SDL_GetRendererProperties(renderer), SDL_PROP_RENDERER_MAX_TEXTURE_SIZE_NUMBER, 0),
            io.Fonts->TexWidth, io.Fonts->TexHeight, font_size);
#endif
    // --font-check <파일>: 카드 DB에 쓰인 글자 중 글꼴에 없는 것(「?」로 나온다)을 파일에 적고 끝낸다(확인용)
    bool font_checked = false;
    for (int i = 1; i + 1 < argc; ++i)
      if (std::string(argv[i]) == "--font-check") {
        io.Fonts->Build();
        ImFont* f = io.Fonts->Fonts[0];
        const std::string text = app.font_text();
        std::vector<unsigned> missing;
        for (size_t at = 0; at < text.size();) {
          // UTF-8 한 글자
          const unsigned char b = static_cast<unsigned char>(text[at]);
          const int n = b < 0x80 ? 1 : b < 0xE0 ? 2 : b < 0xF0 ? 3 : 4;
          unsigned c = n == 1 ? b : b & (0x3F >> (n - 1));
          for (int k = 1; k < n && at + k < text.size(); ++k) c = (c << 6) | (static_cast<unsigned char>(text[at + k]) & 0x3F);
          at += n;
          if (c >= 0x20 && c <= 0xFFFF && !f->FindGlyphNoFallback(static_cast<ImWchar>(c)) &&
              std::find(missing.begin(), missing.end(), c) == missing.end())
            missing.push_back(c);
        }
        if (FILE* out = std::fopen(argv[i + 1], "w")) {
          std::fprintf(out, "missing %zu:", missing.size());
          for (unsigned c : missing) std::fprintf(out, " U+%04X", c);
          std::fprintf(out, "\n");
          std::fclose(out);
        }
        font_checked = true;
      }
    // --shot <파일.bmp>: 몇 프레임 그린 뒤 화면을 저장하고 끝낸다(화면 확인용)
    std::string shot;
    int shot_frames = 0;
    // --click "x,y;rx,y": 화면 좌표를 차례로 누른다(10프레임마다 하나, r을 붙이면 우클릭, "x,y>x2,y2"는 끌어다 놓기). 조작 확인용, --shot과 같이 쓴다
    std::vector<ImVec2> clicks, drops;  // drops: 놓는 자리(끌지 않으면 같은 자리)
    int shot_at = 0;  // --shot-at N: N프레임째에 저장(기본은 클릭이 끝나고 10프레임 뒤)
    std::vector<int> buttons;
    // 저장소 받기: 화면 확인용 실행(--shot)이나 --no-update면 건너뛴다. --update면 그래도 받는다(확인용)
    bool update = true, force = false;
    for (int i = 1; i < argc; ++i) {
      const std::string a = argv[i];
      if (a == "--shot" || a == "--no-update") update = false;
      if (a == "--update") force = true;
    }
    update |= force;
    if (update) {
      wxframe::Updater::remove_old_files(wxtest::data_dir());  // 지난 업데이트가 남긴 .old
      app.start_repos();
    }
    // --until-hint H: --auto가 그 힌트의 요청에 닿으면 멈춘다(화면 확인용)
    uint32_t until_hint = 0;
    for (int i = 1; i + 1 < argc; ++i)
      if (std::string(argv[i]) == "--until-hint") until_hint = static_cast<uint32_t>(std::stoul(argv[i + 1]));
    for (int i = 1; i < argc; ++i) {
      const std::string a = argv[i];
      if (a == "--decks" && i + 2 < argc) {  // --start보다 먼저 적는다
        app.pick_decks(argv[i + 1], argv[i + 2]);
        i += 2;
      }
      if (a == "--vs-ai") app.set_ai_opponent(true);
      if (a == "--ai-vs-ai") app.set_ai_spectate(true);
      if (a == "--start") {
        app.set_fixed_seed(1);  // 화면 확인용: 같은 판
        app.quick_start();
      }
      if (a == "--shot" && i + 1 < argc) shot = argv[++i];
      if (a == "--replay" && i + 1 < argc) app.open_replay(argv[++i]);
      if (a == "--replay-steps" && i + 1 < argc) app.replay_steps(std::stoi(argv[++i]));
      if (a == "--auto" && i + 1 < argc) app.auto_play(std::stoi(argv[++i]), 1, until_hint);
      if (a == "--click" && i + 1 < argc) {
        std::stringstream ss(argv[++i]);
        std::string item;
        while (std::getline(ss, item, ';')) {
          float x = 0, y = 0, x2 = 0, y2 = 0;
          const bool right = !item.empty() && item[0] == 'r';
          if (const int got = std::sscanf(item.c_str() + (right ? 1 : 0), "%f,%f>%f,%f", &x, &y, &x2, &y2); got == 2 || got == 4) {
            clicks.push_back(ImVec2(x, y));
            drops.push_back(got == 4 ? ImVec2(x2, y2) : ImVec2(x, y));
            buttons.push_back(right ? 1 : 0);
          }
        }
      }
      if (a == "--host-local" && i + 1 < argc) app.dev_host(std::stoi(argv[++i]));
      if (a == "--join" && i + 2 < argc) {
        app.dev_join(argv[i + 1], std::stoi(argv[i + 2]));
        i += 2;
      }
      if (a == "--shot-at" && i + 1 < argc) shot_at = std::stoi(argv[++i]);
      if (a == "--preview" && i + 1 < argc) app.set_preview(static_cast<uint32_t>(std::stoul(argv[++i])));
    }
    bool done = font_checked;
#ifdef __ANDROID__
    bool landscape = false;
#endif
    while (!done) {
      SDL_Event e;
      while (SDL_PollEvent(&e)) {
        ImGui_ImplSDL3_ProcessEvent(&e);
#ifdef __ANDROID__
        // scrcpy·adb가 넣는 터치는 기기 번호가 -1이라 SDL이 -2로 바꾸는데, 그게 펜 번호(SDL_PEN_TOUCHID)와 겹쳐
        // 마우스 이벤트로 안 바뀐다(손가락 터치는 된다). 그 터치만 직접 마우스로 넣는다
        if ((e.type == SDL_EVENT_FINGER_DOWN || e.type == SDL_EVENT_FINGER_UP || e.type == SDL_EVENT_FINGER_MOTION) &&
            e.tfinger.touchID == SDL_PEN_TOUCHID) {
          io.AddMouseSourceEvent(ImGuiMouseSource_TouchScreen);
          io.AddMousePosEvent(e.tfinger.x * io.DisplaySize.x, e.tfinger.y * io.DisplaySize.y);
          if (e.type != SDL_EVENT_FINGER_MOTION) io.AddMouseButtonEvent(0, e.type == SDL_EVENT_FINGER_DOWN);
        }
#endif
        if (e.type == SDL_EVENT_QUIT) done = true;
        if (e.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED && e.window.windowID == SDL_GetWindowID(window)) done = true;
      }
      if (app.quit_requested()) done = true;
#ifdef __ANDROID__
      // 대전 중의 뒤로 버튼은 앱을 나가지 않고 창을 닫는다(back_out)
      SDL_SetHint(SDL_HINT_ANDROID_TRAP_BACK_BUTTON, app.in_battle() ? "1" : "0");
      if (app.wants_landscape() != landscape) {
        landscape = !landscape;
        SDL_SetHint(SDL_HINT_ORIENTATIONS, landscape ? "LandscapeLeft LandscapeRight" : "Portrait");
        // SDL은 크기 조절 여부가 바뀔 때 방향 힌트를 다시 읽는다
        SDL_SetWindowResizable(window, false);
        SDL_SetWindowResizable(window, true);
      }
      if (SDL_Rect r; SDL_GetWindowSafeArea(window, &r))
        app.set_safe_area(static_cast<float>(r.y), io.DisplaySize.y - static_cast<float>(r.y + r.h));
#endif
      if (SDL_GetWindowFlags(window) & SDL_WINDOW_MINIMIZED) {
        SDL_Delay(10);
        continue;
      }
      // 저장소에서 카드 DB를 새로 받았으면 새 글자를 담아 글꼴을 다시 만든다(프레임 밖에서만 할 수 있다)
      if (app.take_font_rebuild()) {
        load_fonts(io, font_size, app.font_text());
        ImGui_ImplSDLRenderer3_DestroyDeviceObjects();  // 다음 NewFrame이 글꼴 텍스처를 다시 올린다
      }
      ImGui_ImplSDLRenderer3_NewFrame();
      ImGui_ImplSDL3_NewFrame();
      if (!clicks.empty()) {
        // 0: 옮기기, 2: 누르기, 3: 떼기
        const int k = shot_frames / 10, t = shot_frames % 10;
        if (k < static_cast<int>(clicks.size())) {
          if (t == 0) io.AddMousePosEvent(clicks[k].x, clicks[k].y);
          if (t == 2) io.AddMouseButtonEvent(buttons[k], true);
          const bool drag = drops[k].x != clicks[k].x || drops[k].y != clicks[k].y;
          if (drag && t == 4) io.AddMousePosEvent(drops[k].x, drops[k].y);
          if (t == (drag ? 7 : 3)) io.AddMouseButtonEvent(buttons[k], false);
        }
      }
      ImGui::NewFrame();
      app.draw();
      ImGui::Render();
      SDL_SetRenderScale(renderer, io.DisplayFramebufferScale.x, io.DisplayFramebufferScale.y);
      SDL_SetRenderDrawColor(renderer, 24, 26, 32, 255);
      SDL_RenderClear(renderer);
      ImGui_ImplSDLRenderer3_RenderDrawData(ImGui::GetDrawData(), renderer);
      ++shot_frames;
      if (!shot.empty() && shot_frames == (shot_at > 0 ? shot_at : 10 * (static_cast<int>(clicks.size()) + 1))) {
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
