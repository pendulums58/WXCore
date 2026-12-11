find_package(SDL3 CONFIG REQUIRED)
find_package(imgui CONFIG REQUIRED)
find_package(Stb REQUIRED)
find_package(Libevent CONFIG REQUIRED)
find_package(libgit2 CONFIG REQUIRED)
find_package(CURL REQUIRED)
find_package(miniz CONFIG REQUIRED)

add_executable(wx_frame main.cpp strings.cpp core_loader.cpp game.cpp ai_play.cpp net.cpp online.cpp repo_manager.cpp auth.cpp pic_downloader.cpp repos_view.cpp updater.cpp view.cpp field.cpp deck_editor.cpp lobby.cpp replay_view.cpp textures.cpp icon_text.cpp sounds.cpp theme.cpp vorbis.c)
if(WIN32)
  # exe 아이콘(assets/batoru_path.ico, 원본 assets/icon.png)
  target_sources(wx_frame PRIVATE utf8.manifest batoru_path.rc)
endif()
# 프레임 이름 「バトルパス」(사용자 결정 2026-12-09). 대상 이름은 wx_frame 그대로, 파일만 batoru_path.exe
set_target_properties(wx_frame PROPERTIES OUTPUT_NAME batoru_path)
# dr_mp3(third_party/, 퍼블릭 도메인·MIT-0): 효과음·BGM의 mp3. ogg는 stb_vorbis, wav는 SDL
target_include_directories(wx_frame PRIVATE ${Stb_INCLUDE_DIR} ${PROJECT_SOURCE_DIR}/third_party)
target_link_libraries(wx_frame PRIVATE wxdata wxview wxai SDL3::SDL3 imgui::imgui libevent::core libgit2::libgit2package CURL::libcurl miniz::miniz)
# 클라이언트 버전(자동 업데이트가 update.json의 version과 비교한다)
target_compile_definitions(wx_frame PRIVATE WX_CLIENT_VERSION="${PROJECT_VERSION}")
# 코어는 DLL로 불러온다(core_loader.cpp). 동봉 코어를 exe 옆에 둔다
add_dependencies(wx_frame wxcore_dll)
add_custom_command(TARGET wx_frame POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_FILE:wxcore_dll> $<TARGET_FILE_DIR:wx_frame>)
