# 대전 AI 코어(설계: docs/ai-design.md). 뷰 메시지만 보고 응답한다. 코어 라이브러리는 링크하지 않는다
add_library(wxai STATIC src/ai.cpp src/ai_brain.cpp src/ai_arts.cpp)
target_include_directories(wxai PUBLIC include PRIVATE src)
target_link_libraries(wxai PUBLIC wxview)
