# AI 학습 앱(설계 docs/ai-tools.md 1절). 프레임과 따로 띄우는 앱이다. 학습은 wx_runner를 별도 프로세스로 돌린다
# 화면 없는 부품(진행 JSON·작업·잠금·채택)은 러너도 쓴다(진행 출력, 케이스)
add_library(wxjob STATIC job.cpp)
target_include_directories(wxjob PUBLIC .)
target_link_libraries(wxjob PRIVATE wxdata)  # read_file

if(WX_BUILD_FRAME)
  find_package(SDL3 CONFIG REQUIRED)
  find_package(imgui CONFIG REQUIRED)
  add_executable(wx_trainer main.cpp app.cpp child_process.cpp)
  if(WIN32)
    target_sources(wx_trainer PRIVATE ${CMAKE_SOURCE_DIR}/frame/utf8.manifest)
  endif()
  target_link_libraries(wx_trainer PRIVATE wxjob wxdata SDL3::SDL3 imgui::imgui)
  # 같은 빌드의 러너(exe 옆에 wx_runner.exe가 있으면 그것이 먼저)
  target_compile_definitions(wx_trainer PRIVATE WX_RUNNER_EXE="$<TARGET_FILE:wx_runner>")
  add_dependencies(wx_trainer wx_runner)
endif()
