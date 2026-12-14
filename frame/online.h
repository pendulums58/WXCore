#pragma once
// 온라인 대전(직접 IP·LAN). 방장 PC가 코어를 돌리고, 대전자에게는 그 자리 뷰, 관전자에게는 관전 뷰(공개 정보만)
// 메시지만 보낸다(설계: 실행 위치, 정보 공개). CyanPro(EDOPro)의 방 대기 화면을 따른다: 준비·강퇴·관전·채팅.
// 자리는 P1·P2 두 개. 방장도 관전으로 빠질 수 있고, 그러면 게스트 둘이 두고 방장은 관전 뷰로 본다.
// 화면이 없어도 돌아가므로 러너가 같은 프로세스 안에서 방장·게스트·관전자를 띄워 검사한다.
//
// 패킷(참가자 → 방장)                              패킷(방장 → 참가자)
//   kJoin       u32 프로토콜, u32 스키마,              kWelcome    u8 역할(1 대전자, 2 관전), u8 자리(0 P1, 1 P2)
//               str 이름, str 비밀번호, u8 관전 희망   kRoom       방 상태(RoomState 순서대로, 끝에 자리마다 str 프사)
//               str 프사 파일 이름(끝에 덧붙임: 예전 방장은 무시한다)
//   kDeck       str 덱 파일 내용(JSON)                 kStart      u8 뷰(대전자는 자리 0·1, 관전 2)
//   kReady      u8 준비                                kMessages   메시지들(코어 메시지 + UPDATE)
//   kResponse   u32 개수, u32 값...                    kError      str 이유(보낸 뒤 끊는다)
//   kCancel                                            kBackToRoom 대전을 끝내고 방으로
//   kChat       str 내용                               kChat       str 이름, str 내용
//   kToSpectator / kToDuelist
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

#include "card_db.h"
#include "deck_check.h"
#include "game.h"
#include "net.h"

namespace wxframe {

constexpr uint32_t kProtocol = 7;  // 7: 자리 두 개(방장 관전), 6: UPDATE에 登録者数, 3: 덱 파일이 cid 형식, 4: 판본(UPDATE의 print), 5: UPDATE에 부여된 능력
constexpr uint16_t kDefaultPort = 7911;
constexpr uint16_t kLanPort = 7910;  // 방 찾기(UDP)

enum Packet : uint8_t {
  kJoin = 1,
  kDeck = 2,
  kResponse = 3,
  kCancel = 4,
  kReady = 5,
  kChat = 6,
  kToSpectator = 7,
  kToDuelist = 8,
  kSurrender = 9,  // 대전자가 항복
  // 전용 서버 로비(방에 들어가기 전, docs/server-design.md 3)
  kList = 10,    // u32 프로토콜 → kRoomList
  kCreate = 11,  // str 방 이름, str 비밀번호, str 포맷, str 繭の部屋 id, u8 덱 검사, u8 시간 제한 → 그 방에 들어간다(다음은 kJoin)
  kEnter = 12,   // u32 방 번호 → 그 방에 들어간다(다음은 kJoin)
  kWelcome = 0x81,
  kRoom = 0x82,
  kStart = 0x83,
  kMessages = 0x84,
  kError = 0x85,
  kBackToRoom = 0x86,
  kChatOut = 0x87,
  kRoomList = 0x8A,  // u16 n, 방마다 u32 번호, str 이름, u8 인원, u8 대전 중, u8 잠김, str 포맷, str 繭の部屋 이름, u8 시간 제한, u8 덱 검사
  kTime = 0x89,  // 시간 제한: u8 고르는 플레이어(0xFF 없음), u32 남은 ms ×2
  kReplay = 0x88,  // 대전이 끝나면 리플레이 파일 내용(본문 전체, 길이 제한 없음)
};

// 자리 하나(P1·P2). name이 비면 빈 자리. 방장 자리는 덱을 방장 화면에서만 본다(ready·problems 없음)
struct SeatState {
  std::string name;
  std::string avatar;  // 프사: 데이터 폴더 avatars/의 파일 이름(그림은 보내지 않는다, 없으면 기본 모양)
  bool host = false, ready = false, deck_ok = false;
  std::vector<std::string> problems;
};

// 모두에게 보이는 방 상태
struct RoomState {
  std::string room_name, host_name;
  std::string host_avatar;  // 방장 프사(패킷에는 자리의 avatar로만 간다)
  SeatState seat[2];
  std::vector<std::string> spectators;  // 방장은 빠진다(host_watching)
  bool host_watching = false;
  bool in_duel = false, check_decks = true, locked = false;
  // 방 규칙(만들 때 정한다): format 비면 덱의 포맷대로, mayu_id 비면 繭の部屋 없음. mayu_name은 표시용
  std::string format, mayu_id, mayu_name;
  bool time_limit = false;  // 턴당 3분, 고를 때마다 +3초(3분 상한). docs/server-design.md 5
  bool dedicated = false;   // 전용 서버의 방(방장 = 서버, 자리에 앉지 않는다)
};

// 시간 제한의 지금 상태(방장이 재고 모두에게 보낸다)
struct ClockState {
  bool on = false;
  int player = -1;  // 지금 고르는 플레이어(-1 없음)
  int32_t left_ms[2] = {0, 0};
};
constexpr int32_t kTurnTimeMs = 180000, kResponseBonusMs = 3000;

// 포맷 이름(diva·key·allstar) → 화면 이름. 빈 이름은 「자유」
const char* format_label(const std::string& format);

struct ChatLine {
  std::string name, text;
};

class OnlineHost {
 public:
  OnlineHost(wxtest::CardDb& db, Game& game) : db_(db), game_(game) {}
  // 전용 서버의 방 하나: 공용 Net을 쓰고(포트를 열지 않는다), 서버가 방장이며 자리에 앉지 않는다
  OnlineHost(wxtest::CardDb& db, Game& game, Net& shared, const std::string& room_name, const std::string& password);
  void handle(const Net::Event& e);  // 접속·끊김·패킷 하나(poll이 부른다, 서버는 직접)
  void update();                     // 매 프레임: 시간 제한·메시지 보내기·끝난 대전의 리플레이
  bool empty() const { return members_.empty(); }
  bool dedicated() const { return &net_ != &own_net_; }
  // local_only면 127.0.0.1만(검사용, 방화벽 창이 안 뜬다). LAN 방 찾기 응답도 같이 연다
  bool open(uint16_t port, const std::string& name, const std::string& room_name, const std::string& password,
            std::string& err, bool local_only = false, uint16_t lan_port = kLanPort);
  void close();
  bool is_open() const { return net_.listening(); }
  void poll();  // 프레임마다. 접속·패킷 처리, 대전 메시지 보내기

  const RoomState& room() const { return room_; }
  void set_avatar(const std::string& a) { room_.host_avatar = a; }
  int host_seat() const;  // 방장이 앉은 자리(0·1), 관전이면 -1
  bool can_start() const;
  // 방 규칙. 방을 연 직후(아무도 들어오기 전)에 한 번
  void set_rules(const std::string& format, const std::string& mayu_id, bool check_decks, bool time_limit = false);
  const ClockState& clock() const { return clock_; }
  std::function<int64_t()> now_ms;  // 시계(케이스가 바꿔 끼운다). 비면 steady_clock
  // 방 규칙으로 덱 검사(방장 덱·게스트 덱 둘 다)
  wxtest::DeckCheck check(const wxtest::DeckFile& deck) const;
  void host_to_spectator();  // 대전 밖에서만
  void host_to_duelist();    // 빈 자리(앞쪽부터)에 앉는다
  void kick_seat(int seat);
  void kick_spectator(size_t index);
  void chat(const std::string& text);
  const std::vector<ChatLine>& chat_log() const { return chat_; }
  uint64_t chat_count() const { return chat_count_; }  // 지금까지 받은 줄 수(기록은 200줄까지만 남는다)

  // 대전을 시작한다. 방장이 앉아 있으면 그 자리에 mine, 관전이면 mine은 안 쓴다. 선공은 코어가 정한다
  bool start(const wxtest::DeckFile& mine, uint64_t seed, std::string& err);
  void back_to_room();
  std::string status;  // 화면에 보일 마지막 일

 private:
  struct Member {
    int peer = 0;
    std::string name, avatar;
    bool joined = false;
  };
  void on_packet(const Net::Event& e);
  void flush();
  void send_room();
  void broadcast(uint8_t type, const std::vector<uint8_t>& body);
  void drop(int peer, const std::string& why);
  void add_chat(const std::string& name, const std::string& text);
  Member* member(int peer);
  void start_spectator(int peer);
  int seat_of(int peer) const;  // 없으면 -1
  int free_seat() const;        // 없으면 -1
  void take_seat(int seat, int peer);

  wxtest::CardDb& db_;
  Game& game_;
  Net own_net_;
  Net& net_ = own_net_;  // 서버 방이면 서버의 Net
  UdpSocket lan_;  // LAN 방 찾기에 답한다
  std::string password_;
  uint16_t net_port_ = 0;
  RoomState room_;
  static constexpr int kHostPeer = -1;
  std::vector<Member> members_;  // 접속한 모든 사람(게스트·관전·아직 들어오는 중)
  int seat_[2] = {kHostPeer, 0};  // 자리마다 peer(0 빈 자리, kHostPeer 방장)
  std::vector<int> spectators_;
  bool deck_loaded_[2] = {};
  wxtest::DeckFile deck_[2];         // 게스트가 보낸 덱
  std::vector<uint8_t> pending_[3];  // 뷰마다 아직 안 보낸 메시지(0·1 대전자, 2 관전)
  std::vector<uint8_t> history_;     // 관전 뷰 전체(중간에 들어온 관전자에게)
  bool replay_sent_ = false;         // 이번 대전의 리플레이를 보냈다
  // 시간 제한
  void tick_clock();
  ClockState clock_, clock_sent_;
  uint32_t clock_turn_ = 0xFFFFFFFF;
  size_t clock_steps_ = 0;
  int64_t clock_last_ = 0;
  std::vector<ChatLine> chat_;
  uint64_t chat_count_ = 0;
};

class OnlineGuest {
 public:
  OnlineGuest(wxtest::CardDb& db, Game& game) : db_(db), game_(game) {}
  bool connect(const std::string& ip, uint16_t port, const std::string& name, const std::string& password,
               bool spectate, std::string& err);
  void close();
  void poll();
  void send_deck(const std::string& deck_json);
  void set_ready(bool on);
  void chat(const std::string& text);
  void to_spectator();
  void surrender();  // 대전 중인 대전자만
  // 전용 서버: connect 전에 부르면 접속하자마자 그 방에 들어가거나 방을 만든 뒤 kJoin을 보낸다
  void enter_server_room(uint32_t id);
  void create_server_room(const std::string& room_name, const std::string& password, const std::string& format,
                          const std::string& mayu_id, bool check_decks, bool time_limit);
  void to_duelist();

  bool connected() const { return peer_ != 0 && connected_; }
  bool connecting() const { return peer_ != 0 && !connected_; }
  bool joined() const { return role_ != 0; }
  bool spectating() const { return role_ == 2; }
  int seat() const { return seat_; }  // 대전자일 때 내 자리(0·1)
  bool ready() const { return ready_; }
  const RoomState& room() const { return room_; }
  const ClockState& clock() const { return clock_; }
  const std::vector<ChatLine>& chat_log() const { return chat_; }
  uint64_t chat_count() const { return chat_count_; }  // 지금까지 받은 줄 수(기록은 200줄까지만 남는다)
  std::string status;

 private:
  void on_packet(const Net::Event& e);
  ClockState clock_;

  wxtest::CardDb& db_;
  Game& game_;
  Net net_;
  int peer_ = 0;
  int role_ = 0;  // 0 아직, 1 대전자, 2 관전
  int seat_ = 1;
  bool connected_ = false, ready_ = false, spectate_ = false;
  std::string name_, password_, deck_json_;
  uint8_t pre_type_ = 0;  // kEnter·kCreate(0이면 바로 kJoin)
  std::vector<uint8_t> pre_body_;
  std::string avatar_;

 public:
  void set_avatar(const std::string& a) { avatar_ = a; }

 private:
  RoomState room_;
  std::vector<ChatLine> chat_;
  uint64_t chat_count_ = 0;
};

// 전용 서버의 방 목록 한 줄
struct ServerRoomInfo {
  uint32_t id = 0;
  std::string name, format, mayu_name;
  int players = 0;
  bool in_duel = false, locked = false, time_limit = false, check_decks = true;
};

// 전용 서버에 잠깐 접속해 방 목록을 받는다(받으면 끊는다)
class ServerBrowser {
 public:
  bool refresh(const std::string& ip, uint16_t port, std::string& err);
  void poll();
  bool busy() const { return peer_ != 0; }
  const std::vector<ServerRoomInfo>& rooms() const { return rooms_; }
  std::string status;

 private:
  Net net_;
  int peer_ = 0;
  std::vector<ServerRoomInfo> rooms_;
};

// 설정의 서버 목록: config/configs.json·user_configs.json의 "servers": [{"name", "address", "port"}]
struct ServerEntry {
  std::string name, address;
  uint16_t port = kDefaultPort;
};
std::vector<ServerEntry> load_server_list();

// LAN 방 찾기 결과 한 줄
struct LanRoom {
  std::string ip;
  uint16_t port = 0;
  std::string room_name, host_name;
  int players = 1;
  bool in_duel = false, locked = false;
};

// 게스트 쪽: UDP로 「방 있어?」를 보내고 답을 모은다
class LanFinder {
 public:
  LanFinder();
  ~LanFinder();
  // 브로드캐스트(255.255.255.255)와 extra로 묻는다. local_only면 127.0.0.1 소켓으로 extra에만(검사용)
  bool search(std::string& err, uint16_t lan_port = kLanPort, const std::vector<std::string>& extra = {},
              bool local_only = false);
  void poll();
  const std::vector<LanRoom>& rooms() const { return rooms_; }

 private:
  UdpSocket sock_;
  std::vector<LanRoom> rooms_;
};

}  // namespace wxframe
