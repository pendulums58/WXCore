#pragma once
// 덱 게시판(중계 서버 relay/worker.js의 /board, 설계: 데이터 폴더 「덱 게시판」).
// 초대 코드를 가진 사람이 모두 같은 게시판을 본다. 글 = 제목·닉네임·포맷·설명·덱 파일, 추천 수. 고치기·지우기는 글의 비밀번호로.
// 주소는 configs.json의 urls 중 type "board"(https), 토큰은 그 주소의 키(auth_key)에 저장한 초대 코드
#include <atomic>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace wxframe {

struct BoardPost {
  long long id = 0, likes = 0, created = 0;
  std::string title, author, format, body, deck;  // body·deck은 글 하나를 받을 때만
};

std::string board_url(const std::string& configs_path);  // 없거나 https가 아니면 빈 문자열
bool parse_board_list(const std::string& json, std::vector<BoardPost>& out, bool& more);
bool parse_board_post(const std::string& json, BoardPost& out);
std::string board_error(const std::string& json);  // 서버의 {"error": "…"}(없으면 빈 문자열)
std::string json_quote(const std::string& s);       // "…"(줄 바꿈은 \n, 다른 제어 문자는 뺀다)
std::string url_escape(const std::string& s);       // 검색어를 주소에
std::string board_voter_id();  // 추천용 기기 id(config/board_id.txt, 없으면 만든다)

// 요청 하나씩 작업 스레드에서 보낸다. 끝나면 화면이 take()로 꺼낸다
class BoardClient {
 public:
  struct Result {
    std::string tag, body, err;
    long status = 0;
  };
  ~BoardClient();
  // path: "/board?…" 뒤에 붙는 부분("" · "?page=1" · "/12" · "/12/like"). 앞 요청이 아직이거나 주소·토큰이 없으면 false(이유는 error())
  bool send(const std::string& tag, const char* method, const std::string& path, const std::string& body = {});
  bool busy() const { return busy_; }
  bool take(Result& out);
  std::string error() const;

 private:
  std::thread worker_;
  std::atomic<bool> busy_{false}, stop_{false};
  mutable std::mutex mu_;
  bool done_ = false;
  Result result_;
  std::string error_;
};

}  // namespace wxframe
