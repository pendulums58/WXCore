#pragma once
// 덱 보관함(중계 서버 relay/worker.js의 /decks, 설계: 데이터 폴더 「덱 보관함」).
// 초대 코드마다 덱 묶음 하나 {"<덱 이름>": "<덱 파일 내용>"}. 모든 응답이 바뀐 뒤의 묶음 전체라 목록을 따로 묻지 않는다.
// 주소는 configs.json의 urls 중 type "decks"(https), 토큰은 그 주소의 키(auth_key)에 저장한 초대 코드
#include <atomic>
#include <mutex>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace wxframe {

using DeckList = std::vector<std::pair<std::string, std::string>>;  // 덱 이름, 덱 파일 내용

std::string deck_cloud_url(const std::string& configs_path);  // 없거나 https가 아니면 빈 문자열
bool parse_deck_list(const std::string& json, DeckList& out);  // 서버 응답(문자열 값만 받는다)

class DeckCloud {
 public:
  ~DeckCloud();
  // 작업 스레드에서 보낸다. method "GET"(목록)·"PUT"(name을 body로 올리기)·"DELETE"(name 지우기). 앞 요청이 아직이거나 못 보내면 false
  bool send(const char* method, const std::string& name = {}, const std::string& body = {});
  bool busy() const { return busy_; }
  bool loaded() const;           // 목록을 한 번이라도 받았나
  DeckList decks() const;
  std::string message() const;   // 마지막 오류(성공이면 빈 문자열)

 private:
  std::thread worker_;
  std::atomic<bool> busy_{false}, stop_{false};
  mutable std::mutex mu_;
  DeckList decks_;
  bool loaded_ = false;
  std::string message_;
};

}  // namespace wxframe
