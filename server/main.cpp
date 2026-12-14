// wx_server: 전용 서버(docs/server-design.md 3)
//   wx_server [--port 7911] [--max-rooms 200] [--local]
// 데이터 폴더(카드 DB·스크립트·lflist·오리카 팩)는 클라이언트와 같은 배치. 저장소는 운영자가 git으로 갱신한다
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>

#include "card_db.h"
#include "server.h"

int main(int argc, char** argv) {
  uint16_t port = wxframe::kDefaultPort;
  size_t max_rooms = 200;
  bool local = false;
  for (int i = 1; i < argc; ++i) {
    if (!std::strcmp(argv[i], "--port") && i + 1 < argc) port = static_cast<uint16_t>(std::atoi(argv[++i]));
    else if (!std::strcmp(argv[i], "--max-rooms") && i + 1 < argc) max_rooms = static_cast<size_t>(std::atoi(argv[++i]));
    else if (!std::strcmp(argv[i], "--local")) local = true;
  }
  wxtest::CardDb db;
  if (!db.open_all()) {
    std::fprintf(stderr, "카드 DB를 못 열었다: %s\n", db.error().c_str());
    return 1;
  }
  wxframe::Server server(db);
  server.max_rooms = max_rooms;
  std::string err;
  if (!server.open(port, err, local)) {
    std::fprintf(stderr, "포트 %u를 못 열었다: %s\n", port, err.c_str());
    return 1;
  }
  std::printf("wx_server: 포트 %u, 방 최대 %zu\n", port, max_rooms);
  for (size_t last = 0;;) {
    server.poll();
    if (server.room_count() != last) {
      last = server.room_count();
      std::printf("방 %zu개\n", last);
    }
    std::this_thread::sleep_for(std::chrono::milliseconds(5));
  }
}
