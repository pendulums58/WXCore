#pragma once
// 화면 테마: 어두운 바탕 위의 반투명한 백회색 유리판 + 옅은 회로 무늬(디지털 느낌).
//   패널은 모서리 두 곳을 사선으로 깎은 유리판(얇은 흰 테두리), 회로는 짧은 선·작은 원·빛나는 노드 점,
//   그림 둘레는 모서리 괄호, 버튼은 깎은 판(마우스를 올리면 강조색으로 빛난다).
// 프리셋은 백회색(기본)과 파랑(설정 「화면」)
#include <imgui.h>

namespace wxframe::theme {

constexpr int kColors = 6;  // 0 무색(백회색), 1 청, 2 백, 3 적, 4 녹, 5 흑. 번호는 settings.json에 저장되므로 예전 0·1을 그대로 둔다
constexpr int kOrder[kColors] = {2, 3, 1, 4, 5, 0};  // 설정 견본 순서(위크로스 색 순서: 백·적·청·녹·흑·무색)
int accent();
// 프리셋을 바꾸고 ImGui 색표를 다시 칠한다
void set_accent(int preset);
// 크기·둥글기(처음 한 번, ScaleAllSizes 전에) + 색표
void init_style();

// 테마 색. a는 불투명도(0~1)
ImU32 bg(float a = 1);     // 바탕(어두운 남색 회색)
ImU32 glass(float a);      // 유리판(백회색, 파랑 프리셋은 푸른빛)
ImU32 line(float a = 1);   // 테두리·회로 선
ImU32 hi(float a = 1);     // 강조색(노드 점, 고른 것, 마우스 올림)
ImU32 swatch(int preset);  // 설정 견본

float unit();  // 글자 크기 / 17
// 회로 무늬. 시드가 같으면 같은 무늬(매 프레임 다시 그려도 흔들리지 않는다)
void circuit(ImDrawList* dl, ImVec2 a, ImVec2 b, unsigned seed, float alpha = 1);
// 왼쪽 위·오른쪽 아래를 cut만큼 깎은 판
void chamfer(ImDrawList* dl, ImVec2 a, ImVec2 b, float cut, ImU32 fill, ImU32 border, float thick = 1);
// 유리판: 깎은 판 + 안쪽 회로(circuit_alpha 0이면 없음) + 모서리 강조
void panel(ImDrawList* dl, ImVec2 a, ImVec2 b, unsigned seed, float circuit_alpha = 0.5f);
// 그림 둘레: 얇은 선 + 네 모서리 괄호
void brackets(ImDrawList* dl, ImVec2 a, ImVec2 b);
// 제목 줄: 유리 띠 + 왼쪽 강조 막대 + 아래 선(끝에 노드 점)
void title_strip(ImDrawList* dl, ImVec2 a, ImVec2 b);
// 글자 + 은은한 빛(강조색 번짐)
void glow_text(ImDrawList* dl, ImVec2 pos, float size, ImU32 col, const char* text, float wrap = 0);
// 굵게(같은 글자를 1px 옆에 한 번 더). 글꼴이 하나뿐이라
void bold_text(ImDrawList* dl, ImVec2 pos, float size, ImU32 col, const char* text);
// 작은 깎은 태그(종류 등). 폭을 돌려준다. h=0이면 글자 높이에 맞춘다
float tag(ImDrawList* dl, ImVec2 pos, const char* text, float h = 0);
float tag_width(const char* text, float h = 0);
// 레벨 육각형·리미트 원: 어두운 유리 + 선 테두리 + 가운데 글자
void hex_badge(ImDrawList* dl, ImVec2 c, float r, const char* text, ImU32 text_col = IM_COL32_WHITE);
void circle_badge(ImDrawList* dl, ImVec2 c, float r, const char* text, ImU32 text_col = IM_COL32_WHITE);

// 깎은 판 버튼. 마우스를 올리면 강조색 테두리 + 빛
bool plate_button(const char* label, ImVec2 size);

// 묶음 뒤에 박스 깔기: begin 다음에 내용을 그리고 end에서 그 크기만큼 뒤에 깐다(겹쳐 부를 수 없다).
//   Glass 유리 박스, Solid 밑에 어두운 바탕을 한 번 더 깐 유리(배경 그림 위에서도 글자가 읽힌다), Dark 검은 박스(라이프 버스트)
enum class Box { Glass, Solid, Dark };
void begin_box(Box style = Box::Glass);
void end_box();

}  // namespace wxframe::theme
