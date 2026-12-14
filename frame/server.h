#pragma once
// 전용 서버(docs/server-design.md 3). 포트 하나로 로비(방 목록·만들기·들어가기)를 받고, 방마다 OnlineHost + Game(코어 하나)을 둔다.
// 서버가 방장이고 자리에 앉지 않는다. 둘 다 준비되면 시작하고, 끝나면 리플레이를 보낸 뒤 방으로 돌아간다.
// 화면 없이 돈다(wx_server). 러너가 같은 프로세스에서 127.0.0.1로 검사한다
#include <cstdint>
#include <functional>
#include <map>
#include <memory>
#include <string>
#include <vector>

#include "online.h"

namespace wxframe {

class Server {
 public:
  explicit Server(wxtest::CardDb& db) : db_(db) {}
  ~Server();
  bool open(uint16_t port, std::string& err, bool local_only = false);
  void close();
  void poll();  // 매 프레임(서버 프로그램은 몇 ms마다)
  size_t room_count() const { return rooms_.size(); }
  size_t max_rooms = 200;
  std::function<uint64_t()> seed;  // 대전 시드(케이스가 바꿔 끼운다). 비면 random_device
  std::function<int64_t()> now_ms;  // 방마다 시간 제한 시계(케이스용). 비면 steady_clock

 private:
  struct Room {
    uint32_t id = 0;
    std::unique_ptr<Game> game;
    std::unique_ptr<OnlineHost> host;
    int64_t ended_at = -1;  // 대전이 끝난 시각(조금 뒤 방으로 돌아간다)
  };
  void lobby_packet(const Net::Event& e);
  void enter(int peer, Room& room);
  Room* find(uint32_t id);
  int64_t now() const;

  wxtest::CardDb& db_;
  Net net_;
  std::vector<std::unique_ptr<Room>> rooms_;
  std::map<int, uint32_t> peer_room_;  // 방에 들어간 접속 → 방 번호
  uint32_t next_id_ = 1;
};

}  // namespace wxframe
