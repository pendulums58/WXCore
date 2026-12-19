find_package(SDL3 CONFIG REQUIRED)
find_package(imgui CONFIG REQUIRED)
find_package(Stb REQUIRED)
find_package(Libevent CONFIG REQUIRED)
find_package(libgit2 CONFIG REQUIRED)
find_package(CURL REQUIRED)
find_package(miniz CONFIG REQUIRED)

# 안드로이드: SDL의 자바 액티비티가 libmain.so의 SDL_main을 부른다(android/, tools/android_build.ps1)
if(ANDROID)
  add_library(wx_frame SHARED)
else()
  add_executable(wx_frame)
endif()
if(ANDROID)
  # NDK는 -Werror=format-security를 기본으로 켠다. 화면 문구(wxstr)를 서식으로 쓰는 곳이 걸린다
  target_compile_options(wx_frame PRIVATE -Wno-format-security)
endif()
target_sources(wx_frame PRIVATE main.cpp strings.cpp core_loader.cpp game.cpp ai_play.cpp net.cpp online.cpp repo_manager.cpp auth.cpp pic_downloader.cpp deck_board.cpp board_view.cpp repos_view.cpp updater.cpp view.cpp field.cpp portrait.cpp deck_editor.cpp deck_portrait.cpp deck_image.cpp lobby.cpp replay_view.cpp textures.cpp icon_text.cpp sounds.cpp theme.cpp vorbis.c)
if(WIN32)
  # exe 아이콘(assets/batoru_path.ico, 원본 assets/icon.png)
  target_sources(wx_frame PRIVATE utf8.manifest batoru_path.rc)
  # exe 속성의 버전 정보(batoru_path.rc)
  set_source_files_properties(batoru_path.rc PROPERTIES COMPILE_DEFINITIONS
    "WX_VER_MAJOR=${PROJECT_VERSION_MAJOR};WX_VER_MINOR=${PROJECT_VERSION_MINOR};WX_VER_PATCH=${PROJECT_VERSION_PATCH}")
endif()
# 프레임 이름 「バトルパス」(사용자 결정 2026-12-09). 대상 이름은 wx_frame 그대로, 파일만 batoru_path.exe
set_target_properties(wx_frame PROPERTIES OUTPUT_NAME $<IF:$<PLATFORM_ID:Android>,main,batoru_path>)
# dr_mp3(third_party/, 퍼블릭 도메인·MIT-0): 효과음·BGM의 mp3. ogg는 stb_vorbis, wav는 SDL
target_include_directories(wx_frame PRIVATE ${Stb_INCLUDE_DIR} ${PROJECT_SOURCE_DIR}/third_party)
target_link_libraries(wx_frame PRIVATE wxdata wxview wxai SDL3::SDL3 imgui::imgui libevent::core libgit2::libgit2package CURL::libcurl miniz::miniz)
# 클라이언트 버전(자동 업데이트가 update.json의 version과 비교한다)
target_compile_definitions(wx_frame PRIVATE WX_CLIENT_VERSION="${PROJECT_VERSION}")
# 코어는 DLL로 불러온다(core_loader.cpp). 동봉 코어를 exe 옆에 둔다
add_dependencies(wx_frame wxcore_dll)
add_custom_command(TARGET wx_frame POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_FILE:wxcore_dll> $<TARGET_FILE_DIR:wx_frame>)
