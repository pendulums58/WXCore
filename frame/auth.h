#pragma once
// 비공개 저장소의 토큰(설계: 데이터 폴더 「비공개 저장소·토큰」).
// 토큰은 저장소마다 하나: 키는 github.com/<주인>/<저장소>(raw.githubusercontent.com 그림 주소도 같은 키), GitHub 밖은 호스트 이름.
// Windows 자격 증명 관리자(WXCore:<키>)에 저장한다. 파일에는 남기지 않는다.
// 「다시 묻지 않기」는 config/auth_skip.json의 키 목록.
#include <set>
#include <string>

namespace wxframe {

// https 주소 → 토큰 키. https가 아니면 빈 문자열
std::string auth_key(const std::string& url);
// GitHub 키의 주인(github.com/<주인>/<저장소> → <주인>). GitHub 밖이면 빈 문자열
std::string auth_owner(const std::string& key);
// 그 주소에 토큰을 붙일 때의 HTTP 헤더(GitHub는 「token」, 그 밖은 「Bearer」)
std::string auth_header(const std::string& url, const std::string& token);

// 토큰이 거절됐을 때 이유(화면에 보여 준다). GitHub에 물어 토큰이 맞는지·저장소가 보이는지 확인한다(네트워크, 작업 스레드에서).
// GitHub 밖이면 일반 문구
std::string token_problem(const std::string& key, const std::string& token);
// 위의 판정만: /user 상태, /repos/<주인>/<저장소> 상태(0 = 네트워크 오류)
std::string token_message(long user_status, long repo_status, const std::string& key);

bool token_get(const std::string& key, std::string& out);
bool token_set(const std::string& key, const std::string& token);
void token_erase(const std::string& key);

// 「다시 묻지 않기」 목록
std::set<std::string> load_auth_skip(const std::string& path);
bool save_auth_skip(const std::string& path, const std::set<std::string>& keys);
std::string auth_skip_path();  // <데이터 폴더>/config/auth_skip.json

}  // namespace wxframe
