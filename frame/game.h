#pragma once
// 프레임 쪽 대전 래퍼. 공개 C API만 쓴다(서버·관전도 같은 길).
// 사건은 메시지로 받아 로그에 쌓고, 화면은 매 프레임 조회 API로 그린다.
#include <cstdint>
#include <deque>
#include <functional>
#include <map>
#include <optional>
#include <string>
#include <vector>

#include "card_db.h"
#include "field_model.h"
#include "replay.h"
#include "wx_api.h"

namespace wxframe {

struct ReqOption {
  uint32_t value = 0;  // 응답으로 보낼 값(SELECT_CARDS면 handle, SELECT_ACTION이면 번호)
  uint8_t kind = 0;    // SELECT_ACTION: WX_ACT_*
  uint32_t handle = 0;
  uint16_t zone = 0xFFFF;
  uint32_t effect = 0;
  uint32_t desc = 0;  // 효과 설명 번호(CardDb::desc_text). 0 = 없음
};

struct Request {
  uint8_t type = 0, player = 0;
  uint32_t hint = 0, min = 0, max = 0;
  std::vector<ReqOption> options;
  bool cancelable = false;
  uint32_t source = 0;  // 무엇에 대한 요청인가(카드 handle, 0 = 없음)
  uint32_t source_desc = 0;  // 그 효과의 설명 번호
};

// 로그 한 줄. 그 뷰가 받은 메시지로 만들므로 모르는 카드는 cid 0
struct LogLine {
  enum Kind : uint8_t { Normal, Turn, Phase, System, Error, Activate };  // Activate: 능력·아츠·스펠 발동(카드 그림과 효과 문장)
  Kind kind = Normal;
  int who = -1;        // 그 일이 일어난 쪽 플레이어(없으면 -1)
  std::string text;    // 「드로」「시그니 배치(시그니 좌)」 같은 일
  uint32_t cid = 0;    // 관련 카드(마우스를 올리면 미리보기)
  uint32_t desc = 0;   // 효과 설명 번호(발동 줄). 문장을 아래에 붙인다
  uint16_t print = 1;  // 카드 그림 판본(발동 줄)
  int count = 1;       // 같은 일이 이어지면 묶는다(×N)
  // 발동 줄에 붙는 선택(MSG_CHOICE): 고른 모드의 설명 번호(있으면 효과 전문 대신), 대상 카드, 선언
  std::vector<uint32_t> modes, targets;
  std::string declared;
};

// 화면에 반영한 카드 이동(MSG_MOVE). 프레임이 날아가는 카드를 그린다
struct MoveFx {
  uint32_t old_handle = 0, new_handle = 0;
  uint16_t from = 0xFFFF, to = 0xFFFF;
  const char* sound = nullptr;  // 이 이동의 효과음(화면이 카드가 날아갈 때 튼다)
};

// 화면 연출 사건: 선공 결정(코인토스), 능력·아츠·스펠 발동(MSG_TRIGGER), 효과음(Sounds 자리 이름)
struct FxEvent {
  enum Kind : uint8_t { FirstPlayer, Activate, Sound, Choice };  // Choice: 받아들여진 모드·대상·선언(MSG_CHOICE)
  Kind kind = Activate;
  const char* sound = nullptr;  // Sound: 자리 이름(draw·signi_place 등)
  int who = -1;         // 선공 플레이어 / 발동한 플레이어
  uint32_t handle = 0;  // 발동한 카드
  uint32_t cid = 0;     // 그 뷰가 아는 cid(모르면 0)
  uint32_t desc = 0;    // 효과 설명 번호
  // Choice: 고른 모드의 설명 번호, 대상 카드 handle, 그때의 대상 cid(모르면 0. 화면이 꺼낼 때는 이미 옮겨져 handle이 바뀌었을 수 있다), 선언(숫자·카드명)
  std::vector<uint32_t> modes, targets, target_cids;
  std::string declared;
};

class Game {
 public:
  explicit Game(wxtest::CardDb& db) : db_(db) {}

  // ── 리플레이 ──
  // 이 PC에서 돌린 대전(혼자·AI·방장)은 응답을 기록한다. 저장은 대전이 끝난 뒤 창에서 고른다(save_record).
  // 온라인 게스트·관전자는 끝날 때 방장이 보낸 리플레이를 set_record로 받는다
  wxtest::Replay& record() { return rec_; }
  const wxtest::Replay& record() const { return rec_; }
  bool has_record() const { return !rec_.steps.empty(); }
  void set_record(const wxtest::Replay& r);
  std::string default_replay_name() const;
  // replays/<name>.json(같은 이름이 있으면 _2…). 저장한 경로는 path에
  bool save_record(const std::string& name, std::string& path, std::string& err);
  // 리플레이를 연다: 같은 덱·시드로 대전을 만들고, 응답은 replay_step으로 하나씩 넣는다. 사람에게는 요청을 주지 않는다
  bool start_replay(const wxtest::Replay& r, std::string& err);
  bool replaying() const { return replaying_; }
  bool replay_step();  // 다음 응답 하나. 끝이거나 맞지 않으면 false
  size_t replay_pos() const { return replay_pos_; }
  size_t replay_size() const { return replay_.steps.size(); }
  const wxtest::Replay& replay() const { return replay_; }
  ~Game();
  Game(const Game&) = delete;
  Game& operator=(const Game&) = delete;

  bool start(const wxtest::DeckFile& p1, const wxtest::DeckFile& p2, uint64_t seed, bool practice, std::string& err);
  bool running() const { return duel_ != nullptr || remote_; }
  void reset();

  // 온라인 게스트: 코어 없이 방장이 보낸 메시지(seat 뷰)로 장을 만든다. 응답은 send로 방장에게 보낸다
  using SendFn = std::function<void(const std::vector<uint32_t>& picks, bool cancel)>;
  void start_remote(int seat, SendFn send);
  void feed(const uint8_t* data, size_t n);  // 메시지 여러 개(코어 메시지와 UPDATE)
  bool remote() const { return remote_; }
  // 방장이 관전으로 빠졌을 때: 코어는 돌리지만 화면은 관전 뷰(2)만 보고 요청도 안 보인다(대전자가 원격으로 답한다)
  void set_watch(bool on) { watch_ = on; }
  bool watching() const { return remote_ ? seat_ == 2 : watch_; }
  // 방장: 뷰마다 나가는 메시지(코어 메시지와 UPDATE)를 받는다. 게스트에게 그대로 보낸다
  std::function<void(int view, const uint8_t* m, size_t len)> on_message;

  // 응답이 필요하거나 대전이 끝날 때까지 진행하고 메시지를 꺼낸다
  void advance();
  bool respond(const std::vector<uint32_t>& picks);
  bool cancel();
  // 이 PC의 코어에서 player가 진다(항복·시간 초과·끊김, WX_WIN_*). 리플레이에도 남는다
  bool surrender(int player, uint8_t reason);
  int win_reason() const { return win_reason_; }
  bool undo();

  wx_duel* duel() const { return duel_; }
  // 게스트가 응답을 보내고 방장의 답을 기다리는 동안, 화면 재생이 밀려 있는 동안은 요청이 없는 것으로 보인다
  const std::optional<Request>& request() const { return awaiting_ || watch_ || replaying_ || playing() ? no_request_ : req_; }
  const std::optional<Request>& core_request() const { return req_; }  // 방장: 원격 대전자의 응답을 검사할 때
  uint32_t request_serial() const { return req_serial_; }  // 새 요청마다 바뀐다
  // 원격(게스트·관전)과 방장 관전은 자기 뷰 하나만 보므로 어느 뷰를 물어도 그 뷰로 답한다
  const std::vector<LogLine>& log(int view) const { return log_[fixed(view)]; }
  const std::string& retry(int view) const { return retry_[fixed(view)]; }
  int seat() const { return seat_; }  // 원격일 때 내 뷰(0·1 대전자, 2 관전)
  bool ended() const { return ended_; }
  int winner() const { return winner_; }
  bool practice() const { return practice_; }

  const std::vector<ZoneMeta>& zones() const { return zones_; }
  int zone(uint8_t owner, const std::string& name) const;  // 없으면 -1
  std::string card_label(int view, uint32_t handle);       // 이름(모르면 뒷면)
  // 화면은 뷰마다 장 모델(메시지 + UPDATE로 재구성)을 읽는다. 게스트도 같은 길(설계 결정 2026-11-22)
  wx_card_info card(int view, uint32_t handle);
  std::vector<uint32_t> zone_cards(int view, int zone);
  // 카드의 붙은 카드(attached) 또는 아래 카드(아래 → 위)
  std::vector<uint32_t> hosted(int view, uint32_t host, bool attached);
  const FieldModel& model(int view) const { return shown_[fixed(view) < 3 ? fixed(view) : 0]; }
  const std::vector<wx_granted_info>& granted(int view, uint32_t handle) const { return model(view).granted(handle); }
  // 화면 재생(유프로식 대기): 메시지는 바로 장 모델(model_)에 반영하고, 화면 모델·로그·연출은 줄을 세워 프레임이 하나씩 꺼낸다.
  // 끄면 줄을 세우지 않는다(남은 줄은 한꺼번에 반영). 되돌리기(MSG_RESET)가 오면 그 뷰의 줄은 한꺼번에 반영한다
  void set_animate(bool on);
  bool animate() const { return animate_; }
  // 다음 메시지 하나를 화면에 반영한다. 줄이 비었으면 false. 카드 이동이면 move를 채운다(아니면 move.new_handle 0)
  bool play(int view, MoveFx& move);
  bool next_is_move(int view) const;
  bool playing() const;  // 아직 화면에 반영하지 않은 메시지가 있다
  void flush(int view);  // 그 뷰의 줄을 한꺼번에 반영
  void flush();
  int shown_view(int view) const { return fixed(view); }
  // 쌓인 연출 사건을 꺼낸다. 되돌리기(MSG_RESET)로 다시 받은 메시지는 다음 응답 전까지 쌓지 않는다
  std::vector<FxEvent> take_fx(int view);
  // 검사용: 메시지만으로 재구성한 존 내용이 틀려 UPDATE로 고친 횟수(존 이름별)
  const std::map<std::string, int>& zone_fixes() const { return zone_fixes_; }

  wxtest::CardDb& db() { return db_; }

 private:
  void pull();
  void parse_request(const uint8_t* m, size_t len);
  void handle(int view, const uint8_t* m, size_t len);
  void show(int view, const uint8_t* m, size_t len);  // 화면 모델·로그·연출에 반영
  void enqueue(int view, const uint8_t* m, size_t len);
  // 메시지 하나를 로그 줄로. 로그에 남기지 않는 메시지면 text가 빈 줄
  LogLine describe(int view, const uint8_t* m, size_t len);
  void add_log(int view, LogLine line);
  void log_states(int view, const std::map<uint32_t, uint32_t>& before);  // 동결·ドライブ状態가 바뀐 카드를 로그에
  // MSG_CHOICE를 그 효과의 발동 줄에 붙인다. 발동 줄이 아직 없으면(아츠는 확정 → 대상 → 발동 순) 모아 뒀다가 붙인다
  void attach_choice(int view, int who, uint32_t desc, const LogLine& add);
  // 메시지에 붙는 효과음 자리(없으면 nullptr)
  const char* sound_of(int view, const uint8_t* m, size_t len);
  int fixed(int view) const { return remote_ ? seat_ : watch_ ? 2 : view; }

  wxtest::CardDb& db_;
  wx_duel* duel_ = nullptr;
  std::optional<Request> req_;
  std::vector<LogLine> log_[4];
  LogLine choice_wait_[4];  // 아직 발동 줄이 없는 선택(who·desc·modes·targets·declared만 쓴다)
  std::vector<FxEvent> fx_[4];
  bool fx_mute_ = false;
  bool defer_move_sound_ = false;    // play() 중: 이동 효과음은 연출 사건 대신 MoveFx.sound로
  const char* last_sound_ = nullptr;  // 그때 나온 이동 효과음
  bool guard_open_[4] = {};  // 루리그 어택 뒤 배틀·데미지 전: 패 → 트래시를 가드로 본다(효과음)
  std::string retry_[4];
  std::vector<ZoneMeta> zones_;
  FieldModel model_[3];  // P1·P2·관전. 코어 메시지를 바로 반영한다(UPDATE를 만들 때 쓴다)
  FieldModel shown_[3];  // 화면에 그리는 모델. 재생 줄에서 꺼낸 만큼만 반영한다
  std::deque<std::vector<uint8_t>> queue_[3];
  bool animate_ = false;  // 헤드리스(러너·서버)는 줄을 세우지 않는다. 화면이 켠다
  bool reset_seen_[3] = {};
  bool remote_ = false, awaiting_ = false, watch_ = false;
  int seat_ = 0;
  SendFn send_;
  uint32_t req_serial_ = 0;
  std::optional<Request> no_request_;
  std::map<std::string, int> zone_fixes_;
  bool ended_ = false, practice_ = false;
  int winner_ = -1;
  int win_reason_ = 0;
  wxtest::Replay rec_;
  bool recording_ = false;
  wxtest::Replay replay_;
  bool replaying_ = false;
  size_t replay_pos_ = 0;
};

// 표시용 이름
const char* hint_name(uint32_t hint);
const char* phase_name(uint32_t phase);
std::string zone_label(const std::string& name);

}  // namespace wxframe
