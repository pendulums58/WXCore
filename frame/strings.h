#pragma once
// 화면 문자열(유프로 strings.conf, 결정 2026-12-11). 데이터 폴더마다 lang/<언어>/strings.conf를 data_dirs 순서로 읽고
// 먼저 읽은 것이 이긴다. 「!system 번호 문장」(화면 문구)·「!retry 번호 문장」(응답 거부 사유, %d = 숫자).
// 문장은 C 이스케이프(\n·\t·\"·\\·\xHH)를 쓴다. 고른 언어에 없는 번호는 ko, 그다음 ja.
#include <string>

// 화면 문구. 처음 부를 때 읽는다(정적 초기화에서 불러도 된다). 없는 번호는 「#번호」
const char* wxstr(int id);
// 화면 문구의 %d를 n으로(숫자 앞뒤 말 순서가 언어마다 달라서 문구 하나에 담는다)
std::string wxstr_n(int id, long long n);
// 응답 거부 사유(MSG_RETRY의 WX_RETRY_*·arg)
std::string wxretry(int code, int arg);
// 표시 언어("ko"·"ja"·"en"): config/settings.json의 language. 실행 중에는 바뀌지 않는다(바꾸면 다시 켜야 적용)
const std::string& wxstr_language();
// 읽은 화면 문구를 모두 이은 것. 글꼴이 담을 글자를 정하는 데 쓴다(일본어 화면의 드문 한자)
std::string wxstr_all_text();
