#pragma once
// 화면 문자열(유프로 strings.conf, 결정 2026-12-11). 데이터 폴더마다 lang/<언어>/strings.conf를 data_dirs 순서로 읽고
// 먼저 읽은 것이 이긴다. 「!system 번호 문장」(화면 문구)·「!retry 번호 문장」(응답 거부 사유, %d = 숫자).
// 문장은 C 이스케이프(\n·\t·\"·\\·\xHH)를 쓴다. 고른 언어에 없는 번호는 ko, 그다음 ja.
#include <string>

// 화면 문구. 처음 부를 때 읽는다(정적 초기화에서 불러도 된다). 없는 번호는 「#번호」
const char* wxstr(int id);
// 응답 거부 사유(MSG_RETRY의 WX_RETRY_*·arg)
std::string wxretry(int code, int arg);
// 처음 읽기 전에 부른다. 이미 읽었으면 다음 실행부터 바뀐다(정적 배열에 든 문구가 있어서)
void wxstr_language(const std::string& lang);
