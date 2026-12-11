#pragma once
// script/constant.lua(유프로 constant.lua): 엔진 블록은 코어 상수(wx::script_constants)로 러너가,
// 클래스 블록은 tools/build_db.py가 tools/classes.json·setcodes.json으로 다시 쓴다.
#include <string>

namespace wxtest {

extern const char* const kEngineBegin;
extern const char* const kEngineEnd;

// 엔진 블록(시작·끝 표시 줄 포함)
std::string engine_constants_block();
// path의 엔진 블록만 새로 쓴다. 파일이 없으면 머리말과 빈 클래스 블록까지 만든다. 바뀌었으면 true
bool write_constants(const std::string& path);

}  // namespace wxtest
