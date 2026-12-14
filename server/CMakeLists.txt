# 전용 서버(docs/server-design.md 3). 화면 없이 돈다(SDL·ImGui 없음), 코어는 정적으로 링크한다
add_executable(wx_server main.cpp ${CMAKE_SOURCE_DIR}/frame/server.cpp ${CMAKE_SOURCE_DIR}/frame/game.cpp ${CMAKE_SOURCE_DIR}/frame/strings.cpp ${CMAKE_SOURCE_DIR}/frame/net.cpp ${CMAKE_SOURCE_DIR}/frame/online.cpp)
if(WIN32)
  target_sources(wx_server PRIVATE ${CMAKE_SOURCE_DIR}/frame/utf8.manifest)
endif()
target_include_directories(wx_server PRIVATE ${CMAKE_SOURCE_DIR}/frame)
find_package(Libevent CONFIG REQUIRED)
target_link_libraries(wx_server PRIVATE wxcore wxdata wxview libevent::core)
target_compile_definitions(wx_server PRIVATE WX_CLIENT_VERSION="${PROJECT_VERSION}")
