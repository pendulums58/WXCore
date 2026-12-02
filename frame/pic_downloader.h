#pragma once
// 카드 그림 받기(EDOPro의 ImageDownloader와 같은 역할, 설계: 데이터 폴더 「카드 그림 받기」).
// configs.json의 urls 중 type "pic": {"url": "https://…/{cid}.jpg", "name": "…"}. 화면에 나온 카드의 그림이
// 어느 pics/에도 없으면 목록 순서대로 받아 최상단 pics/에 저장한다. {cid}는 123(판본 1) 또는 123_2(판본 2~).
// 비공개 저장소는 저장소마다 토큰(auth.h). 토큰이 필요하면 그 출처를 멈추고 auth_needed()로 알린다.
#include <atomic>
#include <condition_variable>
#include <deque>
#include <map>
#include <mutex>
#include <set>
#include <string>
#include <thread>
#include <vector>

namespace wxframe {

struct PicSource {
  std::string url, name;
  std::string key;  // 토큰 키(auth_key)
};

// configs.json의 urls에서 type "pic"만. https이고 {cid}가 있고 .jpg·.png로 끝나야 한다
bool load_pic_sources(const std::string& path, std::vector<PicSource>& out, std::string& err);
std::string pic_url(const std::string& tmpl, const std::string& stem);

class PicDownloader {
 public:
  struct Auth {
    std::string key, name, message;
  };
  // 출처 하나의 상태(메뉴 표시용)
  struct SourceState {
    std::string name, key, message;
    bool needs_auth = false, skipped = false;
    int saved = 0, missing = 0;
  };

  ~PicDownloader();
  // tokens: 키 → 토큰(자격 증명 관리자에서 읽은 것), skip: 「다시 묻지 않기」 키
  void start(std::vector<PicSource> sources, const std::string& save_dir, std::map<std::string, std::string> tokens,
             std::set<std::string> skip);
  bool started() const { return started_; }
  void request(const std::string& stem);  // 이미 받았거나 없던 그림은 다시 받지 않는다
  std::vector<std::string> take_done();   // 새로 저장한 그림(stem)
  std::vector<Auth> auth_needed() const;  // 토큰을 물어야 하는 출처(건너뛴 것 빼고)
  std::vector<SourceState> states() const;
  // 토큰을 주면 그 출처를 다시 쓰고, 그 출처 때문에 미뤄 둔 그림을 다시 받는다
  void set_token(const std::string& key, const std::string& token);
  void skip(const std::string& key);  // 이번 실행 동안 묻지 않는다(그 출처는 건너뜀)
  void retry();                       // 없던 그림·건너뛴 출처를 잊고 다시 받는다

 private:
  enum class Access { Unknown, Open, NeedsAuth, Skipped };
  struct Source {
    PicSource cfg;
    std::string token;
    Access access = Access::Unknown;  // Open: 그림이 없을 때 404가 「없음」인 게 확인됨
    std::string message;
    int saved = 0, missing = 0;
  };
  void run();
  // 그림 하나를 출처 순서대로. 받으면 true, 어느 출처가 토큰을 기다리면 waiting
  bool fetch(const std::string& stem, bool& waiting);
  // 404·401·403을 받았을 때: 저장소가 보이는지(GitHub API) 확인해 Open/NeedsAuth를 정한다
  Access probe(const Source& s);

  std::vector<Source> sources_;
  std::string save_dir_;
  mutable std::mutex mu_;
  std::condition_variable cv_;
  std::deque<std::string> queue_;
  std::set<std::string> seen_;     // 요청을 받은 것(큐·받음·없음·대기 전부)
  std::set<std::string> missing_;  // 어느 출처에도 없음
  std::set<std::string> waiting_;  // 토큰을 기다리는 출처가 있어 미룸
  std::vector<std::string> done_;
  std::thread worker_;
  std::atomic<bool> stop_{false};
  bool started_ = false;
};

}  // namespace wxframe
