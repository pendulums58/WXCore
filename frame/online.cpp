#include "online.h"

#include "strings.h"
#include <algorithm>
#include <chrono>

#include "deck_check.h"
#include "json.h"
#include <fstream>
#include <sstream>

namespace wxframe {

namespace {

const char kLanAsk[] = "WXOSS?";
const char kLanAnswer[] = "WXOSS!";

std::string join_lines(const std::vector<std::string>& v) {
  std::string s;
  for (const auto& x : v) s += (s.empty() ? "" : "\n") + x;
  return s;
}

std::vector<std::string> split_lines(const std::string& s) {
  std::vector<std::string> out;
  std::string cur;
  for (char c : s) {
    if (c == '\n') {
      out.push_back(cur);
      cur.clear();
    } else {
      cur += c;
    }
  }
  if (!cur.empty()) out.push_back(cur);
  return out;
}

std::vector<uint8_t> encode_room(const RoomState& r) {
  PacketWriter w;
  w.str(r.room_name).str(r.host_name);
  for (const auto& s : r.seat) w.str(s.name).u8(s.host).u8(s.ready).u8(s.deck_ok).str(join_lines(s.problems));
  w.u16(static_cast<uint32_t>(r.spectators.size()));
  for (const auto& s : r.spectators) w.str(s);
  w.u8(r.host_watching).u8(r.in_duel).u8(r.check_decks).u8(r.locked);
  for (const auto& s : r.seat) w.str(s.avatar);  // 끝에 덧붙임(예전 클라이언트는 무시)
  w.str(r.format).str(r.mayu_id).str(r.mayu_name).u8(r.time_limit).u8(r.dedicated);
  return w.b;
}

RoomState decode_room(PacketReader& r) {
  RoomState s;
  s.room_name = r.str();
  s.host_name = r.str();
  for (auto& seat : s.seat) {
    seat.name = r.str();
    seat.host = r.u8() != 0;
    seat.ready = r.u8() != 0;
    seat.deck_ok = r.u8() != 0;
    seat.problems = split_lines(r.str());
  }
  const uint32_t n = r.u16();
  for (uint32_t i = 0; i < n && r.ok; ++i) s.spectators.push_back(r.str());
  s.host_watching = r.u8() != 0;
  s.in_duel = r.u8() != 0;
  s.check_decks = r.u8() != 0;
  s.locked = r.u8() != 0;
  for (auto& seat : s.seat) seat.avatar = r.str();  // 예전 방장이면 없다(빈 이름)
  s.format = r.str();
  s.mayu_id = r.str();
  s.mayu_name = r.str();
  s.time_limit = r.u8() != 0;
  s.dedicated = r.u8() != 0;
  return s;
}

// 프사 파일 이름: 폴더가 든 이름·너무 긴 이름은 버린다(avatars/ 밖을 읽지 않게)
std::string avatar_name(const std::string& s) {
  if (s.size() > 80 || s.find_first_of("/\\:") != std::string::npos || s.find("..") != std::string::npos) return {};
  return s;
}

bool starts_with(const std::vector<uint8_t>& d, const char* tag) {
  const size_t n = std::char_traits<char>::length(tag);
  return d.size() >= n && std::equal(tag, tag + n, d.begin());
}

}  // namespace

// ── 방장 ──

bool OnlineHost::open(uint16_t port, const std::string& name, const std::string& room_name, const std::string& password,
                      std::string& err, bool local_only, uint16_t lan_port) {
  if (!net_.listen(port, err, local_only)) return false;
  net_port_ = port;
  room_ = RoomState{};
  room_.host_name = name.empty() ? wxstr(1312) : name;
  room_.room_name = room_name.empty() ? room_.host_name + wxstr(1348) : room_name;
  room_.locked = !password.empty();
  password_ = password;
  seat_[0] = kHostPeer;
  seat_[1] = 0;
  std::string lan_err;
  // 같은 PC에서 방을 두 개 열면 방 찾기 포트는 먼저 연 쪽만 쓴다(직접 IP 접속은 된다)
  lan_.open(lan_port, local_only, lan_err);
  status = wxstr(1324) + std::to_string(port) + wxstr(1347) + (lan_.is_open() ? "" : wxstr(1346));
  send_room();  // 자리 이름(방장 P1)을 채운다. 아직 받을 사람은 없다
  return true;
}

OnlineHost::OnlineHost(wxtest::CardDb& db, Game& game, Net& shared, const std::string& room_name, const std::string& password)
    : db_(db), game_(game), net_(shared) {
  room_.host_name = wxstr(1637);
  room_.room_name = room_name.empty() ? wxstr(1638) : room_name;
  room_.locked = !password.empty();
  room_.dedicated = true;
  password_ = password;
  seat_[0] = seat_[1] = 0;
}

void OnlineHost::close() {
  if (dedicated()) {
    for (const auto& m : members_) net_.close(m.peer);
  } else {
    net_.close_all();
  }
  lan_.close();
  members_.clear();
  spectators_.clear();
  seat_[0] = dedicated() ? 0 : kHostPeer;
  seat_[1] = 0;
  deck_loaded_[0] = deck_loaded_[1] = false;
  game_.on_message = nullptr;
  if (game_.running()) game_.reset();
  room_ = RoomState{};
}

OnlineHost::Member* OnlineHost::member(int peer) {
  for (auto& m : members_)
    if (m.peer == peer) return &m;
  return nullptr;
}

void OnlineHost::broadcast(uint8_t type, const std::vector<uint8_t>& body) {
  for (const auto& m : members_)
    if (m.joined) net_.send(m.peer, type, body);
}

int OnlineHost::seat_of(int peer) const {
  for (int i = 0; i < 2; ++i)
    if (seat_[i] == peer) return i;
  return -1;
}

int OnlineHost::host_seat() const { return seat_of(kHostPeer); }

int OnlineHost::free_seat() const { return seat_of(0); }

// 자리를 바꾸면 그 자리의 덱·준비는 처음부터
void OnlineHost::take_seat(int seat, int peer) {
  seat_[seat] = peer;
  deck_loaded_[seat] = false;
  room_.seat[seat] = SeatState{};
}

void OnlineHost::send_room() {
  room_.spectators.clear();
  for (int p : spectators_)
    if (const Member* m = member(p)) room_.spectators.push_back(m->name);
  for (int i = 0; i < 2; ++i) {
    SeatState& s = room_.seat[i];
    s.host = seat_[i] == kHostPeer;
    const Member* m = member(seat_[i]);
    s.name = s.host ? room_.host_name : m ? m->name : "";
    s.avatar = s.host ? room_.host_avatar : m ? m->avatar : "";
    if (s.name.empty()) s = SeatState{};
  }
  room_.host_watching = host_seat() < 0;
  room_.in_duel = game_.running();
  broadcast(kRoom, encode_room(room_));
}

void OnlineHost::add_chat(const std::string& name, const std::string& text) {
  if (text.empty()) return;
  chat_.push_back({name, text});
  ++chat_count_;
  if (chat_.size() > 200) chat_.erase(chat_.begin());
  broadcast(kChatOut, PacketWriter().str(name).str(text).b);
}

void OnlineHost::chat(const std::string& text) { add_chat(room_.host_name, text); }

// 사람이 나간 뒤 정리(끊김·강퇴 공통)
void OnlineHost::drop(int peer, const std::string& why) {
  const Member* m = member(peer);
  const std::string name = m ? m->name : "";
  if (!why.empty()) {
    net_.send(peer, kError, PacketWriter().str(why).b);
    net_.close_later(peer);  // 이유가 도착한 뒤 끊는다
  }
  std::erase_if(members_, [&](const Member& x) { return x.peer == peer; });
  std::erase(spectators_, peer);
  if (const int seat = seat_of(peer); seat >= 0) {
    take_seat(seat, 0);
    // 대전 중에 대전자가 나가면 그 사람이 진다(끊김). 남은 사람은 결과 창·리플레이를 받는다. 재접속은 아직 없다
    if (game_.running() && !game_.ended()) game_.surrender(seat, WX_WIN_DISCONNECT);
  }
  if (!name.empty()) status = name + wxstr(1338) + (why.empty() ? wxstr(1345) : wxstr(1344) + why + ")");
  send_room();
}

void OnlineHost::kick_seat(int seat) {
  if (seat >= 0 && seat < 2 && seat_[seat] > 0) drop(seat_[seat], wxstr(1341));
}

void OnlineHost::host_to_spectator() {
  const int seat = host_seat();
  if (seat < 0 || game_.running()) return;
  take_seat(seat, 0);
  status = wxstr(1343);
  send_room();
}

void OnlineHost::host_to_duelist() {
  const int seat = free_seat();
  if (host_seat() >= 0 || seat < 0 || game_.running()) return;
  take_seat(seat, kHostPeer);
  status = "P" + std::to_string(seat + 1) + wxstr(1342);
  send_room();
}

void OnlineHost::kick_spectator(size_t index) {
  if (index < spectators_.size()) drop(spectators_[index], wxstr(1341));
}

const char* format_label(const std::string& format) {
  if (format == "diva") return wxstr(1115);
  if (format == "key") return wxstr(1114);
  if (format == "allstar") return wxstr(1113);
  return wxstr(1615);
}

// 시간 제한(docs/server-design.md 5): 턴이 바뀌면 둘 다 3분, 고를 차례인 사람만 줄고, 받아들여진 응답마다 +3초(3분 상한).
// 0이 되면 시간 초과로 진다. 코어는 시간을 모른다(결정적이어야 한다)
void OnlineHost::tick_clock() {
  if (!clock_.on || !game_.running() || game_.ended() || !game_.duel()) return;
  const int64_t now = now_ms ? now_ms()
                             : std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
  wx_game_info gi{};
  wx_query_game(game_.duel(), &gi);
  if (gi.turn_count != clock_turn_) {
    clock_turn_ = gi.turn_count;
    clock_.left_ms[0] = clock_.left_ms[1] = kTurnTimeMs;
  }
  // 응답이 받아들여졌으면(취소·항복 말고) 그 사람에게 +3초
  const auto& steps = game_.record().steps;
  if (steps.size() > clock_steps_) {
    const auto& last = steps.back();
    if (!last.cancel && last.surrender < 0 && clock_.player >= 0)
      clock_.left_ms[clock_.player] = std::min(kTurnTimeMs, clock_.left_ms[clock_.player] + kResponseBonusMs);
    clock_steps_ = steps.size();
  }
  const auto& req = game_.core_request();
  const int p = req ? static_cast<int>(req->player) : -1;
  if (p >= 0 && p == clock_.player) clock_.left_ms[p] -= static_cast<int32_t>(std::min<int64_t>(now - clock_last_, kTurnTimeMs));
  clock_.player = p;
  clock_last_ = now;
  if (p >= 0 && clock_.left_ms[p] <= 0) {
    clock_.left_ms[p] = 0;
    game_.surrender(p, WX_WIN_TIMEOUT);
    clock_.player = -1;
  }
  // 초가 바뀌거나 고르는 사람이 바뀌면 알린다
  auto sec = [](int32_t ms) { return (ms + 999) / 1000; };
  if (clock_.player != clock_sent_.player || sec(clock_.left_ms[0]) != sec(clock_sent_.left_ms[0]) ||
      sec(clock_.left_ms[1]) != sec(clock_sent_.left_ms[1])) {
    clock_sent_ = clock_;
    broadcast(kTime, PacketWriter()
                         .u8(clock_.player < 0 ? 0xFF : static_cast<uint32_t>(clock_.player))
                         .u32(static_cast<uint32_t>(clock_.left_ms[0]))
                         .u32(static_cast<uint32_t>(clock_.left_ms[1]))
                         .b);
  }
}

void OnlineHost::set_rules(const std::string& format, const std::string& mayu_id, bool check_decks, bool time_limit) {
  room_.time_limit = time_limit;
  room_.format = format;
  room_.mayu_id = mayu_id;
  room_.mayu_name.clear();
  for (const auto& l : wxtest::mayu_lists())
    if (l.id == mayu_id) room_.mayu_name = l.name;
  room_.check_decks = check_decks;
  send_room();
}

wxtest::DeckCheck OnlineHost::check(const wxtest::DeckFile& deck) const {
  const wxtest::MayuList* mayu = nullptr;
  for (const auto& l : wxtest::mayu_lists())
    if (l.id == room_.mayu_id) mayu = &l;
  wxtest::DeckCheck c = wxtest::check_deck(db_, deck, mayu);
  if (!room_.format.empty() && deck.format != room_.format) {
    char buf[256];
    std::snprintf(buf, sizeof buf, wxstr(1618), format_label(room_.format));
    c.problems.insert(c.problems.begin(), buf);
    c.ok = false;
  }
  return c;
}

bool OnlineHost::can_start() const {
  if (game_.running()) return false;
  for (int i = 0; i < 2; ++i) {
    if (seat_[i] == kHostPeer) continue;  // 방장 덱은 화면이 따로 검사한다
    const SeatState& s = room_.seat[i];
    if (seat_[i] == 0 || !deck_loaded_[i] || !s.ready || (room_.check_decks && !s.problems.empty())) return false;
  }
  return true;
}

void OnlineHost::handle(const Net::Event& e) {
  if (e.kind == Net::Event::Connected) {
    members_.push_back({e.peer, "", "", false});
  } else if (e.kind == Net::Event::Closed) {
    drop(e.peer, "");
  } else {
    on_packet(e);
  }
}

void OnlineHost::poll() {
  net_.poll();
  for (auto& e : net_.take_events()) handle(e);
  // LAN 방 찾기에 답한다: 「WXOSS!」 u32 프로토콜, u16 포트, str 방 이름, str 방장, u8 인원, u8 대전 중, u8 잠김
  std::string ip;
  uint16_t port = 0;
  std::vector<uint8_t> data;
  while (lan_.recv(ip, port, data)) {
    if (!starts_with(data, kLanAsk)) continue;
    PacketWriter w;
    w.b.assign(kLanAnswer, kLanAnswer + 6);
    w.u32(kProtocol).u16(net_port_).str(room_.room_name).str(room_.host_name).u8(static_cast<uint8_t>((seat_[0] != 0) + (seat_[1] != 0))).u8(game_.running()).u8(room_.locked);
    lan_.send_to(ip, port, w.b);
  }
  update();
}

void OnlineHost::update() {
  tick_clock();
  flush();
  // 대전이 끝나면 리플레이를 모두에게(게스트·관전자도 저장할 수 있게. 끝난 뒤라 비공개 정보는 상관없다)
  if (game_.running() && game_.ended() && !replay_sent_) {
    replay_sent_ = true;
    const std::string text = wxtest::replay_to_text(game_.record());
    broadcast(kReplay, std::vector<uint8_t>(text.begin(), text.end()));
  }
}

void OnlineHost::start_spectator(int peer) {
  net_.send(peer, kStart, PacketWriter().u8(2).b);
  // 처음부터 따라잡는다. 패킷 상한을 넘지 않게 메시지 경계에서 나눠 보낸다
  constexpr size_t kChunk = 1024 * 1024;
  size_t begin = 0, pos = 0;
  auto send = [&](size_t end) {
    if (end > begin) net_.send(peer, kMessages, std::vector<uint8_t>(history_.begin() + static_cast<std::ptrdiff_t>(begin), history_.begin() + static_cast<std::ptrdiff_t>(end)));
    begin = end;
  };
  while (pos + 4 <= history_.size()) {
    const size_t len = 4 + (history_[pos] | (history_[pos + 1] << 8) | (history_[pos + 2] << 16) | (static_cast<size_t>(history_[pos + 3]) << 24));
    if (pos > begin && pos + len - begin > kChunk) send(pos);
    pos += len;
  }
  send(history_.size());
}

void OnlineHost::on_packet(const Net::Event& e) {
  Member* m = member(e.peer);
  if (!m) return;
  PacketReader r{e.body};
  if (e.type == kJoin) {
    if (m->joined) return;  // 두 번 들어올 수 없다
    const uint32_t proto = r.u32(), schema = r.u32();
    const std::string name = r.str(), pass = r.str();
    const bool spectate = r.u8() != 0;
    if (!r.ok || proto != kProtocol || schema != WX_SCHEMA_VERSION) return drop(e.peer, wxstr(1340));
    if (pass != password_) return drop(e.peer, wxstr(1339));
    m->name = name.empty() ? wxstr(1311) : name;
    m->avatar = avatar_name(r.str());  // 끝에 덧붙임: 예전 클라이언트는 보내지 않는다
    m->joined = true;
    const int free = !spectate && !game_.running() ? free_seat() : -1;
    const bool seat = free >= 0;
    if (seat) {
      take_seat(free, e.peer);
    } else {
      flush();  // 아직 안 보낸 메시지는 지난 기록으로도 가므로 먼저 보낸다(두 번 받지 않게)
      spectators_.push_back(e.peer);
    }
    net_.send(e.peer, kWelcome, PacketWriter().u8(seat ? 1 : 2).u8(static_cast<uint8_t>(seat ? free : 0)).b);
    status = m->name + wxstr(1338) + (seat ? wxstr(1337) : wxstr(1336));
    send_room();
    for (const auto& c : chat_) net_.send(e.peer, kChatOut, PacketWriter().str(c.name).str(c.text).b);
    if (!seat && game_.running()) start_spectator(e.peer);
    return;
  }
  if (!m->joined) return;
  const int seat = seat_of(e.peer);
  switch (e.type) {
    case kDeck: {
      if (seat < 0 || game_.running()) return;
      const std::string text = r.str();
      if (!r.ok) return;
      std::string err;
      wxtest::DeckFile d;
      SeatState& s = room_.seat[seat];
      s.problems.clear();
      s.ready = false;  // 덱을 바꾸면 준비를 다시
      deck_loaded_[seat] = wxtest::load_deck_text(text, db_, d, err, wxstr(1335));
      if (!deck_loaded_[seat]) {
        s.problems.push_back(err);
      } else {
        deck_[seat] = std::move(d);
        const wxtest::DeckCheck c = check(deck_[seat]);
        s.problems = c.problems;
        if (!c.error.empty()) s.problems.push_back(wxstr(1286) + c.error);
      }
      s.deck_ok = deck_loaded_[seat] && s.problems.empty();
      send_room();
      break;
    }
    case kReady: {
      if (seat < 0 || game_.running()) return;
      SeatState& s = room_.seat[seat];
      s.ready = r.u8() != 0 && deck_loaded_[seat] && (!room_.check_decks || s.problems.empty());
      send_room();
      break;
    }
    case kResponse: {
      const auto& req = game_.core_request();
      if (seat < 0 || !game_.running() || !req || req->player != seat) return;  // 그 대전자 차례가 아니면 무시
      const uint32_t n = r.u32();
      std::vector<uint32_t> picks;
      for (uint32_t i = 0; i < n && r.ok; ++i) picks.push_back(r.u32());
      if (!r.ok) return;
      game_.respond(picks);  // 거부되면 코어가 RETRY를 게스트 뷰로 보낸다
      break;
    }
    case kCancel: {
      const auto& req = game_.core_request();
      if (seat >= 0 && game_.running() && req && req->player == seat) game_.cancel();
      break;
    }
    case kChat: add_chat(m->name, r.str()); break;
    case kSurrender:
      if (seat >= 0 && game_.running() && !game_.ended()) game_.surrender(seat, WX_WIN_SURRENDER);
      break;
    case kToSpectator:
      if (seat < 0 || game_.running()) return;
      take_seat(seat, 0);
      spectators_.push_back(e.peer);
      net_.send(e.peer, kWelcome, PacketWriter().u8(2).u8(0).b);
      send_room();
      break;
    case kToDuelist: {
      const int free = free_seat();
      if (free < 0 || game_.running() || std::find(spectators_.begin(), spectators_.end(), e.peer) == spectators_.end()) return;
      std::erase(spectators_, e.peer);
      take_seat(free, e.peer);
      net_.send(e.peer, kWelcome, PacketWriter().u8(1).u8(static_cast<uint8_t>(free)).b);
      send_room();
      break;
    }
    default: break;
  }
}

bool OnlineHost::start(const wxtest::DeckFile& mine, uint64_t seed, std::string& err) {
  if (!can_start()) {
    err = wxstr(1334);
    return false;
  }
  for (auto& p : pending_) p.clear();
  history_.clear();
  game_.on_message = [this](int view, const uint8_t* m, size_t len) {
    if (view >= 0 && view < 3) pending_[view].insert(pending_[view].end(), m, m + len);
    if (view == 2) history_.insert(history_.end(), m, m + len);
  };
  // 대전 메시지보다 먼저 시작을 알린다
  for (int i = 0; i < 2; ++i)
    if (seat_[i] > 0) net_.send(seat_[i], kStart, PacketWriter().u8(static_cast<uint8_t>(i)).b);
  for (int s : spectators_) net_.send(s, kStart, PacketWriter().u8(2).b);
  game_.set_watch(host_seat() < 0);  // 방장이 관전이면 화면은 관전 뷰만
  const wxtest::DeckFile& p1 = seat_[0] == kHostPeer ? mine : deck_[0];
  const wxtest::DeckFile& p2 = seat_[1] == kHostPeer ? mine : deck_[1];
  replay_sent_ = false;
  clock_ = ClockState{};
  clock_.on = room_.time_limit;
  clock_.left_ms[0] = clock_.left_ms[1] = kTurnTimeMs;
  clock_turn_ = 0xFFFFFFFF;
  clock_steps_ = 0;
  clock_last_ = 0;
  clock_sent_ = ClockState{};
  const bool started = game_.start(p1, p2, seed, false, err);
  for (int i = 0; started && i < 2; ++i) game_.record().side[i].name = room_.seat[i].name;
  if (!started) {
    game_.on_message = nullptr;
    game_.reset();
    broadcast(kBackToRoom, {});
    return false;
  }
  flush();
  send_room();
  return true;
}

void OnlineHost::back_to_room() {
  game_.on_message = nullptr;
  game_.reset();
  for (auto& p : pending_) p.clear();
  history_.clear();
  for (auto& s : room_.seat) s.ready = false;
  broadcast(kBackToRoom, {});
  send_room();
}

void OnlineHost::flush() {
  for (int i = 0; i < 2; ++i)
    if (!pending_[i].empty() && seat_[i] > 0) net_.send(seat_[i], kMessages, pending_[i]);
  if (!pending_[2].empty())
    for (int s : spectators_) net_.send(s, kMessages, pending_[2]);
  for (auto& p : pending_) p.clear();
}

// ── 게스트·관전자 ──

bool OnlineGuest::connect(const std::string& ip, uint16_t port, const std::string& name, const std::string& password,
                          bool spectate, std::string& err) {
  close();
  name_ = name;
  password_ = password;
  spectate_ = spectate;
  peer_ = net_.connect(ip, port, err);
  if (!peer_) return false;
  status = ip + ":" + std::to_string(port) + wxstr(1333);
  return true;
}

void OnlineGuest::close() {
  net_.close_all();
  peer_ = 0;
  role_ = 0;
  connected_ = ready_ = false;
  room_ = RoomState{};
  chat_.clear();
  if (game_.running()) game_.reset();
}

void OnlineGuest::send_deck(const std::string& deck_json) {
  deck_json_ = deck_json;
  ready_ = false;
  if (connected_ && role_ == 1) net_.send(peer_, kDeck, PacketWriter().str(deck_json_).b);
}

void OnlineGuest::set_ready(bool on) {
  if (connected_ && role_ == 1) net_.send(peer_, kReady, PacketWriter().u8(on).b);
}

void OnlineGuest::chat(const std::string& text) {
  if (connected_ && !text.empty()) net_.send(peer_, kChat, PacketWriter().str(text).b);
}

void OnlineGuest::surrender() {
  if (connected_ && game_.remote() && game_.seat() < 2 && !game_.ended()) net_.send(peer_, kSurrender, {});
}

void OnlineGuest::enter_server_room(uint32_t id) {
  pre_type_ = kEnter;
  pre_body_ = PacketWriter().u32(kProtocol).u32(id).b;
}

void OnlineGuest::create_server_room(const std::string& room_name, const std::string& password, const std::string& format,
                                     const std::string& mayu_id, bool check_decks, bool time_limit) {
  pre_type_ = kCreate;
  pre_body_ = PacketWriter().u32(kProtocol).str(room_name).str(password).str(format).str(mayu_id).u8(check_decks).u8(time_limit).b;
}

void OnlineGuest::to_spectator() {
  if (connected_ && role_ == 1) net_.send(peer_, kToSpectator, {});
}

void OnlineGuest::to_duelist() {
  if (connected_ && role_ == 2) net_.send(peer_, kToDuelist, {});
}

void OnlineGuest::poll() {
  net_.poll();
  for (auto& e : net_.take_events()) {
    if (e.peer != peer_) continue;
    if (e.kind == Net::Event::Connected) {
      connected_ = true;
      if (pre_type_) net_.send(peer_, pre_type_, pre_body_);  // 전용 서버: 방에 들어가거나 만든 뒤
      net_.send(peer_, kJoin, PacketWriter().u32(kProtocol).u32(WX_SCHEMA_VERSION).str(name_).str(password_).u8(spectate_).str(avatar_).b);
      status = wxstr(1332);
    } else if (e.kind == Net::Event::Closed) {
      const bool was = connected_;
      peer_ = 0;
      role_ = 0;
      connected_ = false;
      if (game_.running()) game_.reset();
      if (status.rfind(wxstr(1331), 0) != 0) status = was ? wxstr(1330) : wxstr(1329);
    } else {
      on_packet(e);
    }
  }
}

void OnlineGuest::on_packet(const Net::Event& e) {
  PacketReader r{e.body};
  switch (e.type) {
    case kWelcome:
      role_ = static_cast<int>(r.u8());
      seat_ = static_cast<int>(r.u8());
      ready_ = false;
      if (role_ == 1 && !deck_json_.empty()) net_.send(peer_, kDeck, PacketWriter().str(deck_json_).b);
      status = role_ == 1 ? wxstr(1328) : wxstr(1327);
      break;
    case kRoom:
      room_ = decode_room(r);
      ready_ = role_ == 1 && seat_ >= 0 && seat_ < 2 && room_.seat[seat_].ready;
      break;
    case kStart: {
      const int view = static_cast<int>(r.u8());
      if (view < 0 || view > 2 || view != (role_ == 1 ? seat_ : role_ == 2 ? 2 : -1)) break;
      clock_ = ClockState{};  // 시간 제한이면 방장이 곧 kTime을 보낸다
      game_.start_remote(view, [this](const std::vector<uint32_t>& picks, bool cancel) {
        if (cancel) {
          net_.send(peer_, kCancel, {});
          return;
        }
        PacketWriter w;
        w.u32(static_cast<uint32_t>(picks.size()));
        for (uint32_t p : picks) w.u32(p);
        net_.send(peer_, kResponse, w.b);
      });
      status = wxstr(1269);
      break;
    }
    case kMessages:
      if (game_.remote()) game_.feed(e.body.data(), e.body.size());
      break;
    case kTime: {
      clock_.on = true;
      const uint32_t p = r.u8();
      clock_.player = p == 0xFF ? -1 : static_cast<int>(p);
      clock_.left_ms[0] = static_cast<int32_t>(r.u32());
      clock_.left_ms[1] = static_cast<int32_t>(r.u32());
      break;
    }
    case kReplay: {
      wxtest::Replay rec;
      std::string err;
      if (wxtest::parse_replay(std::string(e.body.begin(), e.body.end()), rec, err)) game_.set_record(rec);
      break;
    }
    case kBackToRoom:
      if (game_.running()) game_.reset();
      status = wxstr(1326);
      break;
    case kChatOut: {
      ChatLine c;
      c.name = r.str();
      c.text = r.str();
      chat_.push_back(std::move(c));
      ++chat_count_;
      if (chat_.size() > 200) chat_.erase(chat_.begin());
      break;
    }
    case kError: status = wxstr(1325) + r.str(); break;
    default: break;
  }
}

// ── 전용 서버 방 목록 ──

bool ServerBrowser::refresh(const std::string& ip, uint16_t port, std::string& err) {
  net_.close_all();
  rooms_.clear();
  peer_ = net_.connect(ip, port, err);
  status = peer_ ? ip + ":" + std::to_string(port) + wxstr(1333) : err;
  return peer_ != 0;
}

void ServerBrowser::poll() {
  if (!peer_) return;
  net_.poll();
  for (auto& e : net_.take_events()) {
    if (e.peer != peer_) continue;
    if (e.kind == Net::Event::Connected) {
      net_.send(peer_, kList, PacketWriter().u32(kProtocol).b);
    } else if (e.kind == Net::Event::Closed) {
      peer_ = 0;
      if (status.rfind(wxstr(1325), 0) != 0) status = wxstr(1329);
    } else if (e.type == kRoomList) {
      PacketReader r{e.body};
      rooms_.clear();
      const uint32_t n = r.u16();
      for (uint32_t i = 0; i < n && r.ok; ++i) {
        ServerRoomInfo s;
        s.id = r.u32();
        s.name = r.str();
        s.players = static_cast<int>(r.u8());
        s.in_duel = r.u8() != 0;
        s.locked = r.u8() != 0;
        s.format = r.str();
        s.mayu_name = r.str();
        s.time_limit = r.u8() != 0;
        s.check_decks = r.u8() != 0;
        if (r.ok) rooms_.push_back(std::move(s));
      }
      status.clear();
      net_.close_all();
      peer_ = 0;
    } else if (e.type == kError) {
      PacketReader r{e.body};
      status = wxstr(1325) + r.str();
    }
  }
}

std::vector<ServerEntry> load_server_list() {
  std::vector<ServerEntry> out;
  for (const char* file : {"/config/configs.json", "/config/user_configs.json"}) {
    std::ifstream f(wxtest::data_dir() + file, std::ios::binary);
    if (!f) continue;
    std::stringstream ss;
    ss << f.rdbuf();
    wxtest::Json j;
    if (!wxtest::parse_json(ss.str(), j)) continue;
    const wxtest::Json* list = j.get("servers");
    if (!list || !list->arr()) continue;
    for (const auto& s : *list->arr()) {
      ServerEntry e;
      if (const wxtest::Json* v = s.get("address"); v && v->str()) e.address = *v->str();
      if (const wxtest::Json* v = s.get("name"); v && v->str()) e.name = *v->str();
      if (const wxtest::Json* v = s.get("port"); v && v->num() && *v->num() > 0 && *v->num() < 65536) e.port = static_cast<uint16_t>(*v->num());
      if (e.address.empty()) continue;
      if (e.name.empty()) e.name = e.address;
      out.push_back(std::move(e));
    }
  }
  return out;
}

// ── LAN 방 찾기 ──

LanFinder::LanFinder() = default;
LanFinder::~LanFinder() = default;

bool LanFinder::search(std::string& err, uint16_t lan_port, const std::vector<std::string>& extra, bool local_only) {
  rooms_.clear();
  if (!sock_.is_open() && !sock_.open(0, local_only, err)) return false;
  PacketWriter w;
  w.b.assign(kLanAsk, kLanAsk + 6);
  w.u32(kProtocol);
  if (!local_only) sock_.send_to("255.255.255.255", lan_port, w.b);
  for (const auto& ip : extra) sock_.send_to(ip, lan_port, w.b);
  return true;
}

void LanFinder::poll() {
  std::string ip;
  uint16_t port = 0;
  std::vector<uint8_t> data;
  while (sock_.recv(ip, port, data)) {
    if (!starts_with(data, kLanAnswer)) continue;
    std::vector<uint8_t> body(data.begin() + 6, data.end());
    PacketReader r{body};
    LanRoom room;
    room.ip = ip;
    if (r.u32() != kProtocol) continue;  // 다른 버전의 방은 안 보인다
    room.port = static_cast<uint16_t>(r.u16());
    room.room_name = r.str();
    room.host_name = r.str();
    room.players = static_cast<int>(r.u8());
    room.in_duel = r.u8() != 0;
    room.locked = r.u8() != 0;
    if (!r.ok) continue;
    const bool dup = std::any_of(rooms_.begin(), rooms_.end(), [&](const LanRoom& x) { return x.ip == room.ip && x.port == room.port; });
    if (!dup) rooms_.push_back(std::move(room));
  }
}

}  // namespace wxframe
