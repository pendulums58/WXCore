#include "server.h"

#include <algorithm>
#include <chrono>
#include <random>

#include "strings.h"

namespace wxframe {

Server::~Server() { close(); }

bool Server::open(uint16_t port, std::string& err, bool local_only) { return net_.listen(port, err, local_only); }

void Server::close() {
  for (auto& r : rooms_) r->host->close();
  rooms_.clear();
  peer_room_.clear();
  net_.close_all();
}

int64_t Server::now() const {
  return now_ms ? now_ms()
                : std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}

Server::Room* Server::find(uint32_t id) {
  for (auto& r : rooms_)
    if (r->id == id) return r.get();
  return nullptr;
}

void Server::enter(int peer, Room& room) {
  peer_room_[peer] = room.id;
  Net::Event e;
  e.kind = Net::Event::Connected;
  e.peer = peer;
  room.host->handle(e);  // 다음 패킷(kJoin)부터 방이 받는다
}

void Server::lobby_packet(const Net::Event& e) {
  PacketReader r{e.body};
  if (e.type != kList && e.type != kCreate && e.type != kEnter) return;
  if (r.u32() != kProtocol || !r.ok) {
    net_.send(e.peer, kError, PacketWriter().str(wxstr(1340)).b);
    net_.close_later(e.peer);
    return;
  }
  if (e.type == kList) {
    PacketWriter w;
    w.u16(static_cast<uint32_t>(rooms_.size()));
    for (const auto& room : rooms_) {
      const RoomState& s = room->host->room();
      const int players = !s.seat[0].name.empty() + !s.seat[1].name.empty();
      w.u32(room->id).str(s.room_name).u8(static_cast<uint32_t>(players)).u8(s.in_duel).u8(s.locked);
      w.str(s.format).str(s.mayu_name).u8(s.time_limit).u8(s.check_decks);
    }
    net_.send(e.peer, kRoomList, w.b);
    return;
  }
  if (e.type == kEnter) {
    Room* room = find(r.u32());
    if (!room || !r.ok) {
      net_.send(e.peer, kError, PacketWriter().str(wxstr(1639)).b);
      net_.close_later(e.peer);
      return;
    }
    enter(e.peer, *room);
    return;
  }
  // kCreate
  const std::string name = r.str(), password = r.str(), format = r.str(), mayu = r.str();
  const bool check = r.u8() != 0, time = r.u8() != 0;
  if (!r.ok) return;
  if (rooms_.size() >= max_rooms) {
    net_.send(e.peer, kError, PacketWriter().str(wxstr(1640)).b);
    net_.close_later(e.peer);
    return;
  }
  auto room = std::make_unique<Room>();
  room->id = next_id_++;
  room->game = std::make_unique<Game>(db_);
  room->host = std::make_unique<OnlineHost>(db_, *room->game, net_, name, password);
  room->host->now_ms = now_ms;
  // 포맷 이름은 formats/의 파일 이름 규칙만 받는다(덱 검사가 다시 본다)
  room->host->set_rules(format.size() < 32 ? format : "", mayu, check, time);
  rooms_.push_back(std::move(room));
  enter(e.peer, *rooms_.back());
}

void Server::poll() {
  net_.poll();
  for (auto& e : net_.take_events()) {
    if (auto it = peer_room_.find(e.peer); it != peer_room_.end()) {
      Room* room = find(it->second);
      if (e.kind == Net::Event::Closed) peer_room_.erase(it);
      if (room) room->host->handle(e);
      continue;
    }
    if (e.kind == Net::Event::Packet) lobby_packet(e);  // 로비 접속은 패킷(목록·만들기·들어가기)을 기다린다
  }
  const int64_t t = now();
  for (auto& room : rooms_) {
    OnlineHost& h = *room->host;
    h.update();
    Game& g = *room->game;
    if (!g.running() && h.can_start()) {
      std::string err;
      const uint64_t s = seed ? seed() : (static_cast<uint64_t>(std::random_device{}()) << 32) ^ std::random_device{}();
      h.start(wxtest::DeckFile{}, s, err);
      room->ended_at = -1;
    } else if (g.running() && g.ended()) {
      // 리플레이를 보낸 뒤 잠시 있다가 방으로(게스트는 결과 창을 닫으면 방 화면으로 간다)
      if (room->ended_at < 0) room->ended_at = t;
      else if (t - room->ended_at >= 3000) {
        h.back_to_room();
        room->ended_at = -1;
      }
    }
  }
  // 아무도 없는 방은 지운다
  std::erase_if(rooms_, [](const std::unique_ptr<Room>& r) { return r->host->empty() && !r->game->running(); });
}

}  // namespace wxframe
