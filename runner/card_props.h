#pragma once
// 빌드 도구: 카드 DB(일본어 원문이 든 것)에 card_props 표를 계산해 쓴다(runner/card_props.cpp)
#include <string>

namespace wxtest {

// 쓴 줄 수. 실패하면 -1(err에 이유)
int write_card_props(const std::string& path, std::string& err);

}  // namespace wxtest
