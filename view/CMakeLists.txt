# 뷰 상태(메시지로 장 재구성). 프레임·러너·AI가 같이 쓴다
add_library(wxview STATIC field_model.cpp)
target_include_directories(wxview PUBLIC .)
# 코어 라이브러리는 링크하지 않는다(프레임은 코어를 DLL로 불러온다). make_update의 조회 함수는 쓰는 쪽이 댄다
target_link_libraries(wxview PUBLIC wxcore_headers)
