#include "game.h"

#include "strings.h"
#include <algorithm>
#include <filesystem>
#include <cstdlib>
#include <cstring>
#include <ctime>

#ifndef WX_CLIENT_VERSION
#define WX_CLIENT_VERSION "dev"  // 러너가 같이 빌드할 때
#endif
#include <utility>

namespace wxframe {

namespace {

struct Reader {
  const uint8_t* p;
  size_t n, pos = 0;
  uint32_t get(int bytes) {
    uint32_t v = 0;
    for (int i = 0; i < bytes && pos < n; ++i) v |= static_cast<uint32_t>(p[pos++]) << (8 * i);
    return v;
  }
};

int read_card(void* user, uint32_t cid, wx_card_data* out) {
  return static_cast<wxtest::CardDb*>(user)->fill(cid, out) ? 1 : 0;
}

const char* read_script(void* user, const char* name, size_t* len) {
  static std::string code;
  if (!static_cast<wxtest::CardDb*>(user)->read_script(name, code)) return nullptr;
  *len = code.size();
  return code.c_str();
}

std::vector<LogLine>* g_core_log = nullptr;
void on_log(void*, const char* msg) {
  if (!g_core_log) return;
  LogLine l;
  l.kind = LogLine::Error;
  l.text = std::string(wxstr(1263)) + msg;
  g_core_log->push_back(std::move(l));
}

bool starts_with(const std::string& s, const char* p) { return s.rfind(p, 0) == 0; }

}  // namespace

Game::~Game() { reset(); }

void Game::reset() {
  recording_ = replaying_ = false;
  if (duel_) wx_destroy_duel(duel_);
  duel_ = nullptr;
  req_.reset();
  remote_ = awaiting_ = watch_ = false;
  send_ = nullptr;
}

void Game::start_remote(int seat, SendFn send) {
  reset();
  for (auto& l : log_) l.clear();
  for (auto& r : retry_) r.clear();
  for (auto& m : model_) m.reset();
  for (auto& m : shown_) m.reset();
  for (auto& q : queue_) q.clear();
  zones_.clear();
  zone_fixes_.clear();
  ended_ = false;
  winner_ = -1;
  win_reason_ = 0;
  practice_ = false;
  rec_ = wxtest::Replay{};  // 끝나면 방장이 보낸 리플레이로 채운다(kReplay)
  remote_ = true;
  seat_ = seat;
  send_ = std::move(send);
}

std::vector<FxEvent> Game::take_fx(int view) { return std::exchange(fx_[fixed(view)], {}); }

void Game::feed(const uint8_t* data, size_t n) {
  size_t pos = 0;
  while (pos + 6 <= n) {
    Reader rd{data + pos, n - pos};
    const size_t len = 4 + rd.get(4);
    if (pos + len > n) break;
    handle(seat_, data + pos, len);
    pos += len;
  }
  if (reset_seen_[seat_]) flush(seat_);
  if (zones_.size() != model_[seat_].zones().size()) zones_ = model_[seat_].zones();
}

bool Game::start(const wxtest::DeckFile& p1, const wxtest::DeckFile& p2, uint64_t seed, bool practice,
                 std::string& err) {
  recording_ = replaying_ = false;
  if (duel_) wx_destroy_duel(duel_);
  duel_ = nullptr;
  req_.reset();
  for (auto& l : log_) l.clear();
  for (auto& r : retry_) r.clear();
  for (auto& f : fx_) f.clear();
  fx_mute_ = false;
  std::fill(std::begin(guard_open_), std::end(guard_open_), false);
  ended_ = false;
  winner_ = -1;
  win_reason_ = 0;
  practice_ = practice;

  wx_duel_options o{};
  o.schema_version = WX_SCHEMA_VERSION;
  o.seed = seed;
  o.flags = practice ? WX_FLAG_TEST_MODE : 0;  // 연습 모드면 되돌리기를 쓸 수 있다
  o.first_player = 0xFF;
  o.card_reader = read_card;
  o.script_reader = read_script;
  o.log_handler = on_log;
  o.user = &db_;
  if (wx_create_duel(&o, &duel_) != WX_OK) {
    err = wxstr(1262);
    return false;
  }
  g_core_log = &log_[WX_VIEW_ALL];
  zones_.clear();
  for (auto& m : model_) m.reset();
  for (auto& m : shown_) m.reset();
  for (auto& q : queue_) q.clear();
  zone_fixes_.clear();
  // 덱에서 장마다 고른 판본도 넘긴다(화면용. 메시지에 실려 상대·관전자도 같은 그림을 본다)
  int seat = 0;
  for (const wxtest::DeckFile* d : {&p1, &p2}) {
    std::vector<uint16_t> mp, lp;
    for (size_t i = 0; i < d->main.size(); ++i) mp.push_back(static_cast<uint16_t>(d->print_of(false, i)));
    for (size_t i = 0; i < d->lrig.size(); ++i) lp.push_back(static_cast<uint16_t>(d->print_of(true, i)));
    wx_add_deck_prints(duel_, static_cast<uint8_t>(seat++), d->main.data(), mp.data(), d->main.size(), d->lrig.data(),
                       lp.data(), d->lrig.size());
  }
  // 리플레이 기록: 코어에 넘긴 덱 순서·판본 그대로
  rec_ = wxtest::Replay{};
  rec_.app_version = WX_CLIENT_VERSION;
  rec_.api = wx_api_version();
  {
    const std::time_t now = std::time(nullptr);
    std::tm tm{};
#ifdef _WIN32
    localtime_s(&tm, &now);
#else
    localtime_r(&now, &tm);
#endif
    char buf[32];
    std::strftime(buf, sizeof buf, "%Y-%m-%d %H:%M:%S", &tm);
    rec_.date = buf;
  }
  rec_.seed = seed;
  rec_.flags = o.flags;
  for (int p = 0; p < 2; ++p) {
    const wxtest::DeckFile& d = p == 0 ? p1 : p2;
    auto& s = rec_.side[p];
    s.name = "P" + std::to_string(p + 1);
    s.deck = d.name;
    for (size_t i = 0; i < d.main.size(); ++i) {
      s.main.push_back(d.main[i]);
      s.main_prints.push_back(static_cast<uint32_t>(d.print_of(false, i)));
    }
    for (size_t i = 0; i < d.lrig.size(); ++i) {
      s.lrig.push_back(d.lrig[i]);
      s.lrig_prints.push_back(static_cast<uint32_t>(d.print_of(true, i)));
    }
  }
  recording_ = true;
  wx_start(duel_);
  advance();
  return true;
}

// 파일 이름: 20261206-213000_덱1_vs_덱2(파일 이름에 못 쓰는 글자는 _)
namespace {
std::string clean_name(std::string s) {
  for (char& c : s)
    if (std::strchr("\\/:*?\"<>|", c) || static_cast<unsigned char>(c) < 32) c = '_';
  return s;
}
}  // namespace

std::string Game::default_replay_name() const {
  std::string stamp = rec_.date;
  stamp.erase(std::remove_if(stamp.begin(), stamp.end(), [](char c) { return c == '-' || c == ':'; }), stamp.end());
  std::replace(stamp.begin(), stamp.end(), ' ', '-');
  auto deck = [](const std::string& d) { return d.empty() ? std::string("deck") : d; };
  return clean_name(stamp + "_" + deck(rec_.side[0].deck) + "_vs_" + deck(rec_.side[1].deck));
}

bool Game::save_record(const std::string& name, std::string& path, std::string& err) {
  if (rec_.steps.empty()) {
    err = wxstr(1261);
    return false;
  }
  std::string base = clean_name(name);
  if (base.empty()) base = default_replay_name();
  // 같은 이름이 있으면 덮지 않고 _2, _3을 붙인다
  path = wxtest::replay_dir() + "/" + base + ".json";
  for (int i = 2; std::filesystem::exists(path); ++i) path = wxtest::replay_dir() + "/" + base + "_" + std::to_string(i) + ".json";
  return wxtest::save_replay(path, rec_, err);
}

void Game::set_record(const wxtest::Replay& r) { rec_ = r; }

bool Game::start_replay(const wxtest::Replay& r, std::string& err) {
  wxtest::DeckFile d[2];
  for (int p = 0; p < 2; ++p) {
    d[p].name = r.side[p].deck;
    d[p].main.assign(r.side[p].main.begin(), r.side[p].main.end());
    d[p].lrig.assign(r.side[p].lrig.begin(), r.side[p].lrig.end());
    d[p].main_idx.assign(r.side[p].main_prints.begin(), r.side[p].main_prints.end());
    d[p].lrig_idx.assign(r.side[p].lrig_prints.begin(), r.side[p].lrig_prints.end());
  }
  if (!start(d[0], d[1], r.seed, (r.flags & WX_FLAG_TEST_MODE) != 0, err)) return false;
  recording_ = false;  // 다시 저장하지 않는다
  replaying_ = true;
  replay_ = r;
  replay_pos_ = 0;
  return true;
}

bool Game::replay_step() {
  if (!replaying_ || !duel_ || replay_pos_ >= replay_.steps.size()) return false;
  const wxtest::ReplayStep& s = replay_.steps[replay_pos_];
  const int r = s.surrender >= 0 ? wx_surrender(duel_, static_cast<uint8_t>(s.surrender), static_cast<uint8_t>(s.reason))
                : s.cancel        ? wx_cancel(duel_)
                                  : wx_set_response(duel_, s.picks.data(), s.picks.size());
  if (r != WX_OK) {
    pull();
    log_[WX_VIEW_ALL].push_back(LogLine{LogLine::Error, -1, wxstr(1260) + std::to_string(replay_pos_ + 1) + wxstr(1259)});
    return false;
  }
  ++replay_pos_;
  for (auto& x : retry_) x.clear();
  req_.reset();
  advance();
  return true;
}

int Game::zone(uint8_t owner, const std::string& name) const {
  for (const auto& z : zones_)
    if (z.owner == owner && z.name == name) return z.id;
  return -1;
}

wx_card_info Game::card(int view, uint32_t handle) {
  wx_card_info info{};
  view = fixed(view);
  if (view < 3) {
    if (const wx_card_info* c = shown_[view].card(handle)) info = *c;
  } else if (duel_) {
    wx_query_card(duel_, static_cast<uint8_t>(view), handle, &info);  // 전부 보기(리플레이·검사)는 코어에 직접
  }
  return info;
}

std::vector<uint32_t> Game::hosted(int view, uint32_t host, bool attached) {
  view = fixed(view);
  if (view < 3) return shown_[view].hosted(host, attached);
  std::vector<uint32_t> out;
  if (!duel_) return out;
  const auto query = attached ? wx_query_attached : wx_query_under;
  out.resize(query(duel_, static_cast<uint8_t>(view), host, nullptr, 0));
  query(duel_, static_cast<uint8_t>(view), host, out.data(), out.size());
  return out;
}

std::vector<uint32_t> Game::zone_cards(int view, int zone) {
  if (zone < 0) return {};
  view = fixed(view);
  if (view < 3) return shown_[view].zone(static_cast<uint16_t>(zone));
  std::vector<uint32_t> out;
  if (!duel_) return out;
  out.resize(wx_query_zone(duel_, static_cast<uint8_t>(view), static_cast<uint16_t>(zone), nullptr, 0));
  wx_query_zone(duel_, static_cast<uint8_t>(view), static_cast<uint16_t>(zone), out.data(), out.size());
  return out;
}

std::string Game::card_label(int view, uint32_t handle) {
  const wx_card_info info = card(view, handle);
  if (!info.known) return wxstr(1258);
  return db_.text_of(info.cid).name;
}

void Game::advance() {
  if (!duel_) return;
  for (int i = 0; i < 100000; ++i) {
    const int r = wx_process(duel_);
    pull();
    if (r == WX_END) {
      ended_ = true;
      req_.reset();
      rec_.winner = winner_;
      return;
    }
    if (r == WX_NEED_RESPONSE) return;
  }
}

bool Game::respond(const std::vector<uint32_t>& picks) {
  fx_mute_ = false;
  if (remote_) {
    if (!req_ || awaiting_ || !send_) return false;
    send_(picks, false);
    awaiting_ = true;  // 방장의 답(다음 메시지 또는 RETRY)을 기다린다
    return true;
  }
  if (!duel_ || !req_) return false;
  const int r = wx_set_response(duel_, picks.data(), picks.size());
  if (r == WX_OK) {
    if (recording_) rec_.steps.push_back({false, picks});
    for (auto& s : retry_) s.clear();
    req_.reset();
    advance();
    return true;
  }
  pull();  // RETRY 메시지
  return false;
}

bool Game::surrender(int player, uint8_t reason) {
  if (!duel_ || ended_ || replaying_ || player < 0 || player > 1) return false;
  if (wx_surrender(duel_, static_cast<uint8_t>(player), reason) != WX_OK) return false;
  if (recording_) {
    wxtest::ReplayStep s;
    s.surrender = player;
    s.reason = reason;
    rec_.steps.push_back(std::move(s));
  }
  req_.reset();
  advance();
  return true;
}

bool Game::cancel() {
  if (remote_) {
    if (!req_ || awaiting_ || !send_) return false;
    send_({}, true);
    awaiting_ = true;
    return true;
  }
  if (!duel_ || wx_cancel(duel_) != WX_OK) return false;
  if (recording_) rec_.steps.push_back({true, {}});
  req_.reset();
  advance();
  return true;
}

bool Game::undo() {
  if (remote_ || !duel_ || wx_test_undo(duel_) != WX_OK) return false;
  // 기록도 마지막 응답(과 그 뒤의 취소)까지 뺀다(코어의 되돌리기와 같다)
  if (recording_) {
    while (!rec_.steps.empty() && rec_.steps.back().cancel) rec_.steps.pop_back();
    if (!rec_.steps.empty()) rec_.steps.pop_back();
  }
  req_.reset();
  ended_ = false;
  advance();
  return true;
}

void Game::pull() {
  for (uint8_t v = 0; v < 4; ++v) {
    std::vector<uint8_t> buf(wx_get_messages(duel_, v, nullptr, 0));
    wx_get_messages(duel_, v, buf.data(), buf.size());
    size_t pos = 0;
    while (pos + 6 <= buf.size()) {
      Reader rd{buf.data() + pos, buf.size() - pos};
      const size_t len = 4 + rd.get(4);
      if (v < 3 && on_message) on_message(v, buf.data() + pos, len);
      handle(v, buf.data() + pos, len);
      pos += len;
    }
    if (log_[v].size() > 2000) log_[v].erase(log_[v].begin(), log_[v].begin() + 500);
    // 메시지로 모르는 값(효과 반영 수치, 덱 속 순서 등)은 코어를 조회해 보충한다(EDOPro의 MSG_UPDATE_DATA)
    if (v < 3 && duel_ && !model_[v].zones().empty()) {
      std::vector<uint16_t> fixes;
      const std::vector<uint8_t> upd = model_[v].make_update(duel_, v, &fixes);
      if (!upd.empty()) {
        model_[v].apply(upd.data(), upd.size());
        enqueue(v, upd.data(), upd.size());
        if (on_message) on_message(v, upd.data(), upd.size());
      }
      for (uint16_t z : fixes)
        if (z < model_[v].zones().size()) ++zone_fixes_[model_[v].zones()[z].name];
    }
  }
  if (zones_.size() != model_[0].zones().size()) zones_ = model_[0].zones();
  for (int v = 0; v < 3; ++v)
    if (reset_seen_[v]) flush(v);
}

// 메시지 하나: 장 모델, 요청, 다시 고르기, 승패, 로그
void Game::handle(int v, const uint8_t* m, size_t len) {
  if (len < 6) return;
  Reader rd{m, len, 4};
  const uint32_t type = rd.get(2);
  if (remote_ && awaiting_) {
    // 보낸 응답이 받아들여졌으면 다음 메시지가 오고, 거부됐으면 RETRY가 온다
    if (type == WX_MSG_RETRY) awaiting_ = false;
    else {
      awaiting_ = false;
      req_.reset();
      for (auto& s : retry_) s.clear();
    }
  }
  if (v < 3) model_[v].apply(m, len);
  if (type == WX_MSG_REQUEST) {
    // 혼자 하기는 전부 보기 뷰의 요청을, 게스트는 자기 뷰로 온 요청을 쓴다
    if ((!remote_ && v == WX_VIEW_ALL) || (remote_ && v == seat_)) parse_request(m, len);
  } else if (type == WX_MSG_WAITING) {
    if (remote_) req_.reset();
  } else if (type == WX_MSG_RETRY) {
    Reader r{m, len, 6};
    r.get(1);
    const auto code = static_cast<int>(r.get(2));
    retry_[v] = wxretry(code, static_cast<int32_t>(r.get(4)));  // 문장은 strings.conf의 !retry
  } else if (type == WX_MSG_WIN) {
    ended_ = true;
    Reader wr{m, len, 6};
    winner_ = static_cast<int>(wr.get(1));
    win_reason_ = len > 7 ? static_cast<int>(wr.get(1)) : 0;  // 3.42부터 이유
    if (remote_) req_.reset();
  }
  if (type == WX_MSG_REQUEST || type == WX_MSG_WAITING || type == WX_MSG_RETRY) return;
  if (v < 3 && type == WX_MSG_RESET) {
    queue_[v].clear();  // 되돌리기 전 것은 버리고 다시 받은 메시지는 한꺼번에(pull·feed 끝에서 flush)
    reset_seen_[v] = true;
  }
  enqueue(v, m, len);
}

void Game::enqueue(int v, const uint8_t* m, size_t len) {
  if (v < 3 && (animate_ || !queue_[v].empty())) queue_[v].emplace_back(m, m + len);
  else show(v, m, len);
}

void Game::set_animate(bool on) {
  animate_ = on;
  if (!on) flush();
}

bool Game::playing() const {
  return std::any_of(std::begin(queue_), std::end(queue_), [](const auto& q) { return !q.empty(); });
}

bool Game::next_is_move(int view) const {
  view = fixed(view);
  if (view >= 3 || queue_[view].empty()) return false;
  const auto& m = queue_[view].front();
  return m.size() >= 6 && Reader{m.data(), m.size(), 4}.get(2) == WX_MSG_MOVE;
}

bool Game::play(int view, MoveFx& move) {
  view = fixed(view);
  move = MoveFx{};
  if (view >= 3 || queue_[view].empty()) return false;
  const std::vector<uint8_t> m = std::move(queue_[view].front());
  queue_[view].pop_front();
  if (m.size() >= 22 && Reader{m.data(), m.size(), 4}.get(2) == WX_MSG_MOVE) {
    Reader r{m.data(), m.size(), 6};
    move.old_handle = r.get(4);
    move.new_handle = r.get(4);
    r.get(4);
    move.from = static_cast<uint16_t>(r.get(2));
    move.to = static_cast<uint16_t>(r.get(2));
  }
  defer_move_sound_ = true;
  show(view, m.data(), m.size());
  defer_move_sound_ = false;
  move.sound = last_sound_;
  return true;
}

void Game::flush(int view) {
  if (view < 0 || view >= 3) return;
  reset_seen_[view] = false;
  while (!queue_[view].empty()) {
    const std::vector<uint8_t> m = std::move(queue_[view].front());
    queue_[view].pop_front();
    show(view, m.data(), m.size());
  }
}

void Game::flush() {
  for (int v = 0; v < 3; ++v) flush(v);
}

void Game::show(int v, const uint8_t* m, size_t len) {
  const uint32_t type = Reader{m, len, 4}.get(2);
  // 코인·배리어 효과음. 메시지는 가진 수만 주므로 반영 전 모델과 비교한다
  const char* count_sound = nullptr;
  int repeat = 1;
  if (type == WX_MSG_COIN && v < 3) {
    Reader r{m, len, 6};
    const int p = static_cast<int>(r.get(1));
    const int n = static_cast<int>(r.get(1)), before = static_cast<int>(shown_[v].player(p).coins);
    if (n != before) count_sound = n > before ? "gain_coin" : "coin_bet";
    repeat = std::min(std::abs(n - before), 10);  // 코인 2개면 1개씩 두 번(Sounds가 띄워서 튼다)
  } else if (type == WX_MSG_BARRIER && v < 3) {
    // shortcut: 줄어든 배리어는 모두 공격을 막은 것으로 본다(효과로 잃는 것도 같은 소리). 구분하려면 코어 메시지가 필요
    Reader r{m, len, 6};
    const int p = static_cast<int>(r.get(1));
    const uint32_t signi = r.get(1), lrig = r.get(1);
    if (signi < shown_[v].barrier(p, 0) || lrig < shown_[v].barrier(p, 1)) count_sound = "barrier_guard";
  }
  // 동결·드라이브는 알리는 메시지가 따로 없다: 장의 카드 상태를 전후로 비교한다
  std::map<uint32_t, uint32_t> states;
  const bool watch = v < 3 && (type == WX_MSG_FLAGS || type == kMsgUpdate);
  if (watch)
    for (const ZoneMeta& z : zones_)
      if (starts_with(z.name, "signi") || starts_with(z.name, "lrig_center") || starts_with(z.name, "lrig_assist"))
        for (uint32_t h : shown_[v].zone(z.id))
          if (const wx_card_info* c = shown_[v].card(h)) states[h] = c->flags;
  if (v < 3) shown_[v].apply(m, len);  // 로그를 만들기 전에 장 모델부터
  if (watch) log_states(v, states);
  if (type == WX_MSG_RESET) {
    fx_[v].clear();
    fx_mute_ = true;
  } else if (!fx_mute_ && type == WX_MSG_START) {
    FxEvent f;
    f.kind = FxEvent::FirstPlayer;
    f.who = static_cast<int>(Reader{m, len, 6}.get(1));
    fx_[v].push_back(f);
  } else if (!fx_mute_ && type == WX_MSG_CHOICE) {
    // 모드·대상·선언만 연출에(에나 지불 등은 이동으로 보인다)
    Reader r{m, len, 6};
    FxEvent f;
    f.kind = FxEvent::Choice;
    f.who = static_cast<int>(r.get(1));
    const uint32_t rtype = r.get(1), hint = r.get(4);
    f.handle = r.get(4);
    f.desc = r.get(4);
    f.cid = f.handle ? card(v, f.handle).cid : 0;
    const uint32_t n = r.get(2);
    for (uint32_t i = 0; i < n; ++i) {
      const uint32_t val = r.get(4), d = r.get(4);
      if (hint == WX_HINT_MODE && d) f.modes.push_back(d);
      else if (hint == WX_HINT_TARGET && rtype == WX_REQ_SELECT_CARDS && val) {
        f.targets.push_back(val);
        f.target_cids.push_back(card(v, val).cid);
      }
      else if (hint == WX_HINT_DECLARE) f.declared += (f.declared.empty() ? "" : ", ") + std::to_string(val);
      else if (hint == WX_HINT_ANNOUNCE || hint == WX_HINT_BOND) f.declared += (f.declared.empty() ? "" : ", ") + db_.text_of(val).name;
      else if (hint == WX_HINT_CLASS) f.declared += (f.declared.empty() ? "" : ", ") + db_.class_name(val);
    }
    if (!f.modes.empty() || !f.targets.empty() || !f.declared.empty()) fx_[v].push_back(std::move(f));
  } else if (!fx_mute_ && type == WX_MSG_TRIGGER) {
    Reader r{m, len, 6};
    FxEvent f;
    f.who = static_cast<int>(r.get(1));
    f.handle = r.get(4);
    f.desc = r.get(4);
    f.cid = card(v, f.handle).cid;
    fx_[v].push_back(f);
  }
  last_sound_ = nullptr;
  if (const char* s = count_sound ? count_sound : sound_of(v, m, len); s && !fx_mute_) {
    if (type == WX_MSG_MOVE && defer_move_sound_) {
      last_sound_ = s;
    } else {
      FxEvent f;
      f.kind = FxEvent::Sound;
      f.sound = s;
      for (int i = 0; i < repeat; ++i) fx_[v].push_back(f);
    }
  }
  if (type == WX_MSG_RESET) {
    log_[v].clear();
    LogLine l;
    l.kind = LogLine::System;
    l.text = wxstr(1257);
    log_[v].push_back(std::move(l));
  } else if (type == WX_MSG_WIN) {
    LogLine l;
    l.kind = LogLine::System;
    l.who = static_cast<int>(Reader{m, len, 6}.get(1));
    l.text = wxstr(1256);
    log_[v].push_back(std::move(l));
  } else if (type != kMsgUpdate) {
    add_log(v, describe(v, m, len));
  }
}

void Game::parse_request(const uint8_t* m, size_t len) {
  Reader r{m, len, 6};
  Request q;
  q.type = static_cast<uint8_t>(r.get(1));
  q.player = static_cast<uint8_t>(r.get(1));
  q.hint = r.get(4);
  q.min = r.get(4);
  q.max = r.get(4);
  const uint32_t n = r.get(2);
  for (uint32_t i = 0; i < n; ++i) {
    ReqOption o;
    if (q.type == WX_REQ_SELECT_ACTION) {
      o.value = i;
      o.kind = static_cast<uint8_t>(r.get(1));
      o.handle = r.get(4);
      o.zone = static_cast<uint16_t>(r.get(2));
      o.effect = r.get(4);
      o.desc = r.get(4);
    } else if (q.type == WX_REQ_SELECT_CARDS) {
      o.value = o.handle = r.get(4);
    } else {
      o.value = r.get(4);
      o.handle = r.get(4);
      o.desc = r.get(4);
    }
    q.options.push_back(o);
  }
  q.cancelable = r.get(1) != 0;
  q.source = r.get(4);
  q.source_desc = r.get(4);
  req_ = std::move(q);
  ++req_serial_;
}

void Game::attach_choice(int view, int who, uint32_t desc, const LogLine& add) {
  auto merge = [&](LogLine& to) {
    to.modes.insert(to.modes.end(), add.modes.begin(), add.modes.end());
    to.targets.insert(to.targets.end(), add.targets.begin(), add.targets.end());
    if (!add.declared.empty()) to.declared += (to.declared.empty() ? "" : ", ") + add.declared;
  };
  // 이미 있는 발동 줄(자동·【出】 등은 발동을 알린 뒤 처리 중에 고른다). 최근 몇 줄만 본다
  auto& log = log_[view];
  for (size_t k = 0; k < log.size() && k < 12; ++k) {
    LogLine& l = log[log.size() - 1 - k];
    if (l.kind == LogLine::Turn) break;
    if (l.kind == LogLine::Activate && l.desc == desc && l.who == who) {
      merge(l);
      return;
    }
  }
  LogLine& w = choice_wait_[view & 3];
  if (w.desc != desc || w.who != who) w = LogLine{};
  w.desc = desc;
  w.who = who;
  merge(w);
}

void Game::log_states(int view, const std::map<uint32_t, uint32_t>& before) {
  for (const auto& [h, was] : before) {
    const wx_card_info* c = shown_[view].card(h);
    if (!c) continue;
    LogLine l;
    l.who = c->controller;
    l.cid = c->cid;
    const uint32_t on = c->flags & ~was, off = was & ~c->flags;
    if (on & 16) l.text = wxstr(1670);
    else if (on & 2) l.text = wxstr(1671);
    else if ((off & 2) && (c->flags & 1) && shown_[view].game().phase == WX_PHASE_UP) l.text = wxstr(1672);
    add_log(view, std::move(l));  // 글이 없으면 넣지 않는다
  }
}

void Game::add_log(int view, LogLine line) {
  if (line.text.empty()) return;
  auto& log = log_[view];
  // 같은 쪽의 같은 일이 카드를 모른 채 이어지면 묶는다(라이프 클로스 7장, 리프레시 등)
  if (!log.empty() && line.kind == LogLine::Normal && line.cid == 0) {
    LogLine& last = log.back();
    if (last.kind == LogLine::Normal && last.cid == 0 && last.desc == line.desc && last.who == line.who &&
        last.text == line.text) {
      ++last.count;
      return;
    }
  }
  log.push_back(std::move(line));
}

// 효과음 자리. 로그 줄(describe)과 같은 구분을 쓴다. 가드는 메시지가 따로 없어 「루리그 어택 뒤 패 → 트래시」로 본다
const char* Game::sound_of(int view, const uint8_t* m, size_t len) {
  Reader r{m, len, 4};
  const uint32_t type = r.get(2);
  auto zname = [&](uint32_t z) -> std::string { return z < zones_.size() ? zones_[z].name : ""; };
  bool& guard = guard_open_[view & 3];
  switch (type) {
    case WX_MSG_NEW_TURN:
    case WX_MSG_NEW_PHASE:
    case WX_MSG_BATTLE:
    case WX_MSG_DAMAGE: guard = false; return nullptr;
    case WX_MSG_ATTACK: {
      const wx_card_info c = card(view, r.get(4));
      guard = zname(c.zone).rfind("lrig", 0) == 0;
      return "attack";
    }
    case WX_MSG_TRIGGER: return "activation";  // 【起】·【自】·【出】·라이프 버스트·아츠·스펠·피스 모두
    case WX_MSG_SHUFFLE: {
      const std::string z = zname(r.get(2));
      return z.size() >= 4 && z.compare(z.size() - 4, 4, "deck") == 0 ? "shuffle" : nullptr;  // main_deck·lrig_deck
    }
    case WX_MSG_MOVE: {
      r.get(4);
      r.get(4);
      r.get(4);
      const uint32_t from = r.get(2), to = r.get(2);
      r.get(1);
      const uint32_t kind = r.get(1);
      if (from == 0xFFFF || kind != 0) return nullptr;
      const std::string f = zname(from), t = zname(to);
      auto signi = [](const std::string& z) { return z.rfind("signi", 0) == 0; };
      if (f == "main_deck" && t == "hand") return "draw";
      if (f == "life_cloth" && t == "check") {
        guard = false;
        return "life_crash";
      }
      if (f == "hand" && t == "trash" && guard) {
        guard = false;
        return "guard";
      }
      if (signi(t) && !signi(f)) return "signi_place";
      if (signi(f) && (t == "trash" || t == "ena")) return "banish";
      if (f == "lrig_deck" && (t == "lrig_center" || t.rfind("lrig_assist", 0) == 0)) return "grow";
      if (t == "key" && f != "key") return "unlock_key";
      return nullptr;
    }
    default: return nullptr;
  }
}

// 로그 한 줄. 그 뷰가 받은 메시지라 모르는 카드는 이미 가려져 있다
LogLine Game::describe(int view, const uint8_t* m, size_t len) {
  Reader r{m, len, 4};
  const uint32_t type = r.get(2);
  LogLine l;
  auto zlabel = [&](uint32_t z) -> std::string { return z < zones_.size() ? zone_label(zones_[z].name) : "?"; };
  auto zname = [&](uint32_t z) -> std::string { return z < zones_.size() ? zones_[z].name : ""; };
  auto zowner = [&](uint32_t z) { return z < zones_.size() ? static_cast<int>(zones_[z].owner) : -1; };
  // handle로 지금 이 뷰가 아는 카드(모르면 0)
  auto cid_of = [&](uint32_t handle) { return card(view, handle).cid; };
  auto cname = [&](uint32_t cid) -> std::string { return cid ? db_.text_of(cid).name : wxstr(1118); };
  switch (type) {
    case WX_MSG_NEW_TURN: {
      l.kind = LogLine::Turn;
      l.who = static_cast<int>(r.get(1));
      l.text = std::to_string(r.get(4)) + wxstr(1255);
      return l;
    }
    case WX_MSG_START:
      l.kind = LogLine::System;
      l.who = static_cast<int>(r.get(1));
      l.text = wxstr(1254);
      return l;
    case WX_MSG_NEW_PHASE:
      l.kind = LogLine::Phase;
      l.text = phase_name(r.get(4));
      return l;
    case WX_MSG_MOVE: {
      r.get(4);
      r.get(4);
      const uint32_t cid = r.get(4), from = r.get(2), to = r.get(2);
      r.get(1);
      const uint32_t kind = r.get(1);
      if (from == 0xFFFF) return l;  // 덱을 만들 때의 생성은 로그에 넣지 않는다
      const std::string f = zname(from), t = zname(to);
      // 체크 존을 거쳐 치우는 이동(스펠 처리 뒤, 크러시 뒤)은 앞 줄로 충분하다
      if (f == "check" && t != "hand") return l;
      l.who = zowner(to) >= 0 ? zowner(to) : zowner(from);
      l.cid = cid;
      if (f == "main_deck" && t == "hand") l.text = wxstr(1166);
      else if (f == "main_deck" && t == "life_cloth") l.text = wxstr(1253);
      else if (f == "life_cloth" && t == "check") l.text = wxstr(1252);
      else if (f == "trash" && t == "main_deck") l.text = wxstr(1251);
      else if (kind == 5) l.text = wxstr(1250) + zlabel(to) + ")";
      else if (starts_with(t, "signi") && kind == 0 && from == to) l.text = wxstr(1249) + zlabel(to) + ")";
      else if (kind == 4) l.text = wxstr(1248) + zlabel(to) + ")";
      else if (starts_with(t, "signi") && !starts_with(f, "signi")) l.text = wxstr(1247) + zlabel(to) + ")";
      else if (starts_with(t, "signi")) l.text = wxstr(1246) + zlabel(from) + " → " + zlabel(to) + ")";
      else if (f == "lrig_deck" && (t == "lrig_center" || starts_with(t, "lrig_assist"))) l.text = wxstr(1245) + zlabel(to) + ")";
      else if (f == "lrig_deck" && t == "key") l.text = wxstr(1108);
      else if (t == "check" && f == "hand") l.text = wxstr(1244);
      else if (t == "check" && f == "lrig_deck") l.text = wxstr(1243);
      else if (t == "check") l.text = wxstr(1242) + zlabel(from) + ")";
      else if (t == "ena" && starts_with(f, "signi")) l.text = wxstr(1241) + zlabel(from) + ")";
      else if (t == "ena") l.text = wxstr(1240) + zlabel(from) + ")";
      else if (t == "trash" && f == "hand") l.text = wxstr(1239);
      else if (t == "trash") l.text = wxstr(1238) + zlabel(from) + ")";
      else if (t == "hand") l.text = wxstr(1237) + zlabel(from) + ")";
      else l.text = zlabel(from) + " → " + zlabel(to);
      return l;
    }
    case WX_MSG_SHUFFLE: return l;  // 덱 셔플은 리프레시·서치 줄로 충분하다
    case WX_MSG_ATTACK: {
      const wx_card_info c = card(view, r.get(4));
      l.who = c.controller;
      l.cid = c.cid;
      l.text = wxstr(1033);
      return l;
    }
    case WX_MSG_BATTLE: {
      const wx_card_info a = card(view, r.get(4)), d = card(view, r.get(4));
      const int32_t ap = static_cast<int32_t>(r.get(4)), dp = static_cast<int32_t>(r.get(4));
      l.who = a.controller;
      l.cid = a.cid;
      l.text = wxstr(1236) + cname(a.cid) + " " + std::to_string(ap) + " vs " + cname(d.cid) + " " + std::to_string(dp);
      return l;
    }
    case WX_MSG_DAMAGE:
      l.who = static_cast<int>(r.get(1));
      l.text = wxstr(1235);
      return l;
    case WX_MSG_REFRESH:
      l.who = static_cast<int>(r.get(1));
      l.text = wxstr(1234);
      return l;
    case WX_MSG_COIN: {
      l.who = static_cast<int>(r.get(1));
      l.text = wxstr(1233) + std::to_string(r.get(1)) + wxstr(1000);
      return l;
    }
    case WX_MSG_SUBSCRIBERS: {
      l.who = static_cast<int>(r.get(1));
      l.text = wxstr(1148) + std::to_string(r.get(4)) + wxstr(1147);
      return l;
    }
    case WX_MSG_MARKER: {
      const uint32_t z = r.get(2), kind = r.get(1);
      l.who = zowner(z);
      const std::string name = kind == 2 ? wxstr(1232) : wxstr(1231);
      l.text = name + (r.get(1) ? wxstr(1230) : wxstr(1229)) + zlabel(z) + ")";
      return l;
    }
    case WX_MSG_TRIGGER: {
      l.kind = LogLine::Activate;
      l.who = static_cast<int>(r.get(1));
      const wx_card_info c = card(view, r.get(4));
      l.cid = c.cid;
      l.print = std::max<uint16_t>(1, c.print);
      l.desc = r.get(4);
      l.text = wxstr(1228);
      // 먼저 온 선택(아츠·스펠: 모드는 선언 때, 대상은 확정 뒤 발동 전)
      LogLine& w = choice_wait_[view & 3];
      if (l.desc && w.desc == l.desc && w.who == l.who) {
        l.modes = std::move(w.modes);
        l.targets = std::move(w.targets);
        l.declared = std::move(w.declared);
      }
      w = LogLine{};
      return l;
    }
    case WX_MSG_CHOICE: {
      // 받아들여진 선택: 모드·대상·선언만 로그에(에나 지불 등은 이동으로 보인다)
      const int who = static_cast<int>(r.get(1));
      const uint32_t rtype = r.get(1), hint = r.get(4);
      r.get(4);
      const uint32_t sd = r.get(4), n = r.get(2);
      LogLine add;
      for (uint32_t i = 0; i < n; ++i) {
        const uint32_t v = r.get(4), d = r.get(4);
        if (hint == WX_HINT_MODE && d) add.modes.push_back(d);
        else if (hint == WX_HINT_TARGET && rtype == WX_REQ_SELECT_CARDS) add.targets.push_back(cid_of(v));
        else if (hint == WX_HINT_DECLARE) add.declared += (add.declared.empty() ? "" : ", ") + std::to_string(v);
        else if (hint == WX_HINT_ANNOUNCE || hint == WX_HINT_BOND) add.declared += (add.declared.empty() ? "" : ", ") + cname(v);
        else if (hint == WX_HINT_CLASS) add.declared += (add.declared.empty() ? "" : ", ") + db_.class_name(v);
      }
      if (add.modes.empty() && add.targets.empty() && add.declared.empty()) return l;
      if (sd) {
        attach_choice(view, who, sd, add);
        return l;
      }
      // 이 뷰가 모르는 카드의 효과: 줄로 남긴다
      l.who = who;
      if (!add.targets.empty()) {
        l.text = wxstr(1227);
        for (uint32_t c : add.targets) l.text += " " + cname(c);
      } else if (!add.declared.empty()) {
        l.text = wxstr(1125) + add.declared;
      } else {
        l.text = wxstr(1208);
      }
      return l;
    }
    case WX_MSG_REVEAL: {
      const uint32_t h = r.get(4);
      l.cid = r.get(4);
      if (!l.cid) return l;
      l.who = card(view, h).owner;
      l.text = wxstr(1226);
      return l;
    }
    default: return l;
  }
}

const char* hint_name(uint32_t hint) {
  switch (hint) {
    case WX_HINT_MULLIGAN: return wxstr(1225);
    case WX_HINT_START_LRIG: return wxstr(1224);
    case WX_HINT_CENTER_LRIG: return wxstr(1223);
    case WX_HINT_ENA_CHARGE: return wxstr(1222);
    case WX_HINT_GROW: return wxstr(1221);
    case WX_HINT_PAY_ENA: return wxstr(1220);
    case WX_HINT_MAIN: return wxstr(1190);
    case WX_HINT_REMOVE: return wxstr(1219);
    case WX_HINT_ATTACK_SIGNI: return wxstr(1218);
    case WX_HINT_ATTACK_LRIG: return wxstr(1217);
    case WX_HINT_GUARD: return wxstr(1036);
    case WX_HINT_DISCARD: return wxstr(1216);
    case WX_HINT_TRIGGER_ORDER: return wxstr(1215);
    case WX_HINT_USE_TRIGGER: return wxstr(1214);
    case WX_HINT_LIFEBURST: return wxstr(1213);
    case WX_HINT_RULE_TRASH: return wxstr(1212);
    case WX_HINT_SCRIPT: return wxstr(1211);
    case WX_HINT_PRE_ATTACK: return wxstr(1210);
    case WX_HINT_DEFENSE: return wxstr(1209);
    case WX_HINT_CUTIN: return wxstr(1032);
    case WX_HINT_TARGET: return wxstr(1139);
    case WX_HINT_MODE: return wxstr(1208);
    case WX_HINT_SELECT: return wxstr(1207);
    case WX_HINT_ZONE: return wxstr(1206);
    case WX_HINT_EXCEED: return wxstr(1205);
    case WX_HINT_ENCORE: return wxstr(1204);
    case WX_HINT_DECLARE: return wxstr(1203);
    case WX_HINT_ORDER: return wxstr(1202);
    case WX_HINT_BET: return wxstr(1201);
    case WX_HINT_TRAP: return wxstr(1200);
    case WX_HINT_ANNOUNCE: return wxstr(1199);
    case WX_HINT_PILE: return wxstr(1198);
    case WX_HINT_BOND: return wxstr(1197);
    case WX_HINT_CLASS: return wxstr(1613);
    case WX_HINT_REARRANGE: return wxstr(1684);
    case WX_HINT_RESONA: return wxstr(1196);
    default: return wxstr(1195);
  }
}

const char* phase_name(uint32_t phase) {
  switch (phase) {
    case WX_PHASE_UP: return wxstr(1194);
    case WX_PHASE_DRAW: return wxstr(1193);
    case WX_PHASE_ENA: return wxstr(1192);
    case WX_PHASE_GROW: return wxstr(1191);
    case WX_PHASE_MAIN: return wxstr(1190);
    case WX_PHASE_ATTACK: return wxstr(1189);
    case WX_PHASE_END: return wxstr(1188);
    default: return "";
  }
}

std::string zone_label(const std::string& name) {
  static const std::map<std::string, std::string> m = {
      {"main_deck", wxstr(1099)},          {"life_cloth", wxstr(1187)},         {"lrig_deck", wxstr(1186)},
      {"hand", wxstr(1185)},               {"trash", wxstr(1184)},              {"lrig_trash", wxstr(1183)},
      {"ena", wxstr(1152)},              {"check", wxstr(1182)},                {"exclude", wxstr(1181)},          {"beat", wxstr(1180)}, {"lrig_facedown", wxstr(1179)},
      {"lrig_center", wxstr(1076)},      {"lrig_assist_left", wxstr(1178)}, {"lrig_assist_right", wxstr(1177)},
      {"key", wxstr(1108)},                {"signi_left", wxstr(1176)},      {"signi_center", wxstr(1175)},
      {"signi_right", wxstr(1174)}, {"cheer", wxstr(1173)},
  };
  auto it = m.find(name);
  return it != m.end() ? it->second : name;
}

}  // namespace wxframe
