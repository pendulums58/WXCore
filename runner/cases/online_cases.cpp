// 온라인 대전: 같은 프로세스 안에서 방장·게스트·관전자를 127.0.0.1로 잇는다.
// 게스트·관전자는 코어 없이 메시지 + UPDATE로 장을 만들므로, 그 장이 방장 코어의 해당 뷰와 같아야 한다.
#include <algorithm>
#include <functional>
#include <random>

#include "online.h"
#include "test.h"

namespace {

std::vector<uint32_t> random_picks(const wxframe::Request& r, std::mt19937_64& rng) {
  if (r.type == WX_REQ_YES_NO) return {static_cast<uint32_t>(rng() % 2)};
  std::vector<uint32_t> vals;
  for (const auto& o : r.options) vals.push_back(o.value);
  std::shuffle(vals.begin(), vals.end(), rng);
  const uint32_t hi = std::min<uint32_t>(r.max, static_cast<uint32_t>(vals.size()));
  const uint32_t lo = std::min(r.min, hi);
  vals.resize(lo + static_cast<uint32_t>(rng() % (hi - lo + 1)));
  return vals;
}

wxtest::CardDb& db() {
  static wxtest::CardDb d;
  if (!d.is_open()) d.open(wxtest::data_dir() + "/wixoss.db");
  return d;
}

std::string deck_text(const char* name) {
  std::string t;
  wxtest::read_deck_text(wxtest::data_dir() + "/decks/" + name + ".json", t);
  return t;
}

// cond가 참이 될 때까지 돌린다
bool pump_until(const std::function<void()>& pump, const std::function<bool()>& cond, int limit = 3000) {
  for (int i = 0; i < limit; ++i) {
    if (cond()) return true;
    pump();
  }
  return cond();
}

}  // namespace

TEST_CASE("online: 방장·게스트가 끝까지 두고, 중간에 들어온 관전자까지 장이 방장 코어의 뷰와 같다", "설계: 실행 위치(온라인), 정보 공개") {
  std::string err;
  wxtest::DeckFile host_deck;
  CHECK(wxtest::load_deck(wxtest::data_dir() + "/decks/WXDi-D01_ancient_surprise.json", db(), host_deck, err));
  for (uint64_t seed = 1; seed <= 3; ++seed) {
    wxframe::Game hg(db()), gg(db()), sg(db());
    wxframe::OnlineHost host(db(), hg);
    wxframe::OnlineGuest guest(db(), gg), spec(db(), sg);
    const uint16_t port = static_cast<uint16_t>(27911 + seed);
    CHECK(host.open(port, "방장", "방", "", err, true, static_cast<uint16_t>(28911 + seed)));
    CHECK(host.room().seat[0].name == "방장" && host.room().seat[0].host && !host.room().host_watching);  // 방을 열자마자
    CHECK(guest.connect("127.0.0.1", port, "게스트", "", false, err));
    guest.send_deck(deck_text("WDK09_blue_umr"));
    auto pump = [&] {
      host.poll();
      guest.poll();
      spec.poll();
    };
    CHECK(pump_until(pump, [&] { return host.room().seat[1].deck_ok; }));
    CHECK(!host.can_start());  // 준비 전에는 시작할 수 없다
    guest.set_ready(true);
    CHECK(pump_until(pump, [&] { return host.can_start() && guest.ready(); }));
    CHECK(host.room().seat[1].name == "게스트" && guest.room().seat[0].name == "방장" && guest.room().seat[0].host);
    CHECK(host.start(host_deck, seed, err));

    std::mt19937_64 rng(seed);
    bool same = true, spec_joined = false;
    int guest_turns = 0, idle = 0, steps = 0;
    for (; steps < 200000 && !hg.ended(); ++steps) {
      pump();
      if (!spec_joined && guest_turns == 3) {  // 대전 중간에 관전자가 들어온다
        CHECK(spec.connect("127.0.0.1", port, "관전자", "", true, err));
        spec_joined = true;
      }
      const auto& hr = hg.request();
      if (hr && hr->player == 0) {
        const wxframe::Request copy = *hr;
        bool done = false;
        for (int a = 0; a < 300 && !done; ++a) done = hg.respond(random_picks(copy, rng));
        if (!done && copy.cancelable) hg.cancel();
        idle = 0;
      } else if (gg.request()) {
        same &= gg.model(1).make_update(hg.duel(), 1).empty();  // 게스트 장 == 방장 코어의 게스트 뷰
        ++guest_turns;
        gg.respond(random_picks(*gg.request(), rng));
        idle = 0;
      } else if (++idle > 5000) {
        break;
      }
    }
    pump_until(pump, [] { return false; }, 300);  // 마지막 메시지까지
    if (!hg.ended()) std::printf("    seed %llu: 끝나지 않음\n", static_cast<unsigned long long>(seed));
    CHECK(hg.ended());
    CHECK(gg.ended() && gg.winner() == hg.winner());
    CHECK(guest_turns > 3 && same);
    CHECK(gg.model(1).make_update(hg.duel(), 1).empty());
    // 관전자: 처음부터 따라잡아 공개 정보만 본다
    CHECK(spec.spectating() && sg.running() && sg.seat() == 2);
    CHECK(sg.ended() && sg.winner() == hg.winner());
    CHECK(sg.model(2).make_update(hg.duel(), 2).empty());
    CHECK(!sg.request());
    // 끝나면 방장이 리플레이를 보낸다: 게스트·관전자도 방장과 같은 기록을 갖는다(docs/server-design.md 6)
    CHECK(gg.has_record() && sg.has_record());
    CHECK(gg.record().steps.size() == hg.record().steps.size() && sg.record().seed == hg.record().seed);
    CHECK(gg.record().side[1].name == "게스트");
    // 방으로 돌아가면 준비가 풀린다
    host.back_to_room();
    CHECK(pump_until(pump, [&] { return !gg.running() && !sg.running(); }));
    CHECK(!host.room().seat[1].ready && !host.can_start());
    host.close();
    guest.close();
    spec.close();
  }
}

TEST_CASE("online: 비밀번호·채팅·강퇴·관전 전환", "CyanPro 방 대기 화면") {
  std::string err;
  wxframe::Game hg(db()), g1(db()), g2(db()), g3(db());
  wxframe::OnlineHost host(db(), hg);
  wxframe::OnlineGuest a(db(), g1), b(db(), g2), c(db(), g3);
  auto pump = [&] {
    host.poll();
    a.poll();
    b.poll();
    c.poll();
  };
  CHECK(host.open(27950, "방장", "비밀방", "1234", err, true, 28950));
  CHECK(host.room().locked);
  // 비밀번호가 틀리면 들어오지 못한다
  CHECK(c.connect("127.0.0.1", 27950, "틀림", "0000", false, err));
  CHECK(pump_until(pump, [&] { return !c.connected() && !c.connecting(); }));
  CHECK(c.status.find("비밀번호") != std::string::npos);
  // 첫 사람은 대전자, 둘째는 자리가 차서 관전
  CHECK(a.connect("127.0.0.1", 27950, "에이", "1234", false, err));
  CHECK(pump_until(pump, [&] { return a.joined(); }));
  CHECK(b.connect("127.0.0.1", 27950, "비", "1234", false, err));
  CHECK(pump_until(pump, [&] { return b.joined(); }));
  CHECK(!a.spectating() && b.spectating());
  CHECK(pump_until(pump, [&] { return a.room().spectators.size() == 1; }));
  // 채팅은 모두에게
  a.chat("안녕");
  host.chat("어서 와");
  CHECK(pump_until(pump, [&] { return b.chat_log().size() == 2 && a.chat_log().size() == 2; }));
  // 방장 말은 바로, 게스트 말은 방장을 거쳐 퍼지므로 순서는 보지 않는다
  CHECK(std::any_of(b.chat_log().begin(), b.chat_log().end(), [](const auto& c) { return c.name == "에이" && c.text == "안녕"; }));
  CHECK(std::any_of(a.chat_log().begin(), a.chat_log().end(), [](const auto& c) { return c.name == "방장" && c.text == "어서 와"; }));
  CHECK(host.chat_log().size() == 2);
  // 대전자가 관전으로 가면 자리가 비고, 관전자가 대전자로 들어간다
  a.to_spectator();
  CHECK(pump_until(pump, [&] { return a.spectating() && host.room().seat[1].name.empty(); }));
  b.to_duelist();
  CHECK(pump_until(pump, [&] { return !b.spectating() && b.joined() && host.room().seat[1].name == "비"; }));
  // 강퇴
  host.kick_seat(1);
  CHECK(pump_until(pump, [&] { return !b.connected(); }));
  CHECK(b.status.find("내보냈다") != std::string::npos);
  CHECK(host.room().seat[1].name.empty());
  host.kick_spectator(0);
  CHECK(pump_until(pump, [&] { return !a.connected(); }));
  host.close();
}

TEST_CASE("online: 방장이 관전으로 빠지면 게스트 둘이 P1·P2로 끝까지 두고, 방장은 관전 뷰만 본다", "CyanPro 방 대기 화면(방장도 관전), 설계: 정보 공개") {
  std::string err;
  wxtest::DeckFile unused;
  wxframe::Game hg(db()), g1(db()), g2(db());
  wxframe::OnlineHost host(db(), hg);
  wxframe::OnlineGuest a(db(), g1), b(db(), g2);
  auto pump = [&] {
    host.poll();
    a.poll();
    b.poll();
  };
  CHECK(host.open(27970, "방장", "방", "", err, true, 28970));
  CHECK(a.connect("127.0.0.1", 27970, "에이", "", false, err));
  a.send_deck(deck_text("WDK09_blue_umr"));
  CHECK(pump_until(pump, [&] { return a.joined() && host.room().seat[1].name == "에이"; }));
  // 방장이 빠지면 P1이 비고, 다음 사람이 P1에 앉는다
  host.host_to_spectator();
  CHECK(host.host_seat() == -1 && host.room().host_watching && host.room().seat[0].name.empty());
  CHECK(b.connect("127.0.0.1", 27970, "비", "", false, err));
  b.send_deck(deck_text("WXDi-D01_ancient_surprise"));
  CHECK(pump_until(pump, [&] { return b.joined() && !b.spectating() && b.seat() == 0 && a.seat() == 1; }));
  CHECK(pump_until(pump, [&] { return host.room().seat[0].deck_ok && host.room().seat[1].deck_ok; }));
  CHECK(!host.can_start());
  a.set_ready(true);
  b.set_ready(true);
  CHECK(pump_until(pump, [&] { return host.can_start() && a.room().host_watching; }));
  CHECK(host.start(unused, 7, err));
  CHECK(hg.watching() && !hg.request());

  wxframe::Game* seat_game[2] = {&g2, &g1};  // 비가 P1, 에이가 P2
  std::mt19937_64 rng(7);
  bool same = true;
  int turns[2] = {}, idle = 0;
  for (int steps = 0; steps < 200000 && !hg.ended(); ++steps) {
    pump();
    bool acted = false;
    for (int i = 0; i < 2 && !acted; ++i) {
      wxframe::Game& g = *seat_game[i];
      if (!g.request()) continue;
      same &= g.model(i).make_update(hg.duel(), static_cast<uint8_t>(i)).empty();
      ++turns[i];
      g.respond(random_picks(*g.request(), rng));
      acted = true;
    }
    CHECK(!hg.request());  // 방장 화면에는 요청이 안 보인다
    idle = acted ? 0 : idle + 1;
    if (idle > 5000) break;
  }
  pump_until(pump, [] { return false; }, 300);
  CHECK(hg.ended() && g1.ended() && g2.ended() && g1.winner() == hg.winner() && g2.winner() == hg.winner());
  CHECK(turns[0] > 3 && turns[1] > 3 && same);
  // 방장 화면은 관전 뷰: 어느 뷰를 물어도 관전 뷰 장이고, 그 장은 코어의 관전 뷰와 같다
  CHECK(&hg.model(0) == &hg.model(2) && hg.model(2).make_update(hg.duel(), 2).empty());
  // 방으로 돌아가 방장이 빈 자리 없이 다시 앉으려 하면 안 된다(자리가 다 찼다)
  host.back_to_room();
  CHECK(pump_until(pump, [&] { return !g1.running() && !g2.running(); }));
  host.host_to_duelist();
  CHECK(host.host_seat() == -1);
  a.to_spectator();
  CHECK(pump_until(pump, [&] { return a.spectating() && host.room().seat[1].name.empty(); }));
  host.host_to_duelist();
  CHECK(host.host_seat() == 1 && !host.room().host_watching && host.room().seat[1].host);
  host.close();
}

TEST_CASE("online: LAN 방 찾기는 방 이름·방장·인원·잠김을 알려 준다", "CyanPro LAN 창") {
  std::string err;
  wxframe::Game hg(db());
  wxframe::OnlineHost host(db(), hg);
  CHECK(host.open(27960, "방장", "찾을 방", "pw", err, true, 28960));
  wxframe::LanFinder finder;
  CHECK(finder.search(err, 28960, {"127.0.0.1"}, true));
  CHECK(pump_until([&] { host.poll(); finder.poll(); }, [&] { return !finder.rooms().empty(); }));
  CHECK(finder.rooms().size() == 1);
  if (!finder.rooms().empty()) {
    const auto& r = finder.rooms()[0];
    CHECK(r.ip == "127.0.0.1" && r.port == 27960 && r.room_name == "찾을 방" && r.host_name == "방장");
    CHECK(r.players == 1 && r.locked && !r.in_duel);
  }
  host.close();
}

TEST_CASE("online: 프사는 파일 이름만 방 상태로 오간다(관전자에게도)", "사용자 결정 2026-12-12(프사는 파일 이름만)") {
  std::string err;
  wxframe::Game hg(db()), g1(db()), g2(db());
  wxframe::OnlineHost host(db(), hg);
  wxframe::OnlineGuest a(db(), g1), b(db(), g2);
  auto pump = [&] {
    host.poll();
    a.poll();
    b.poll();
  };
  CHECK(host.open(27970, "방장", "프사방", "", err, true, 28970));
  host.set_avatar("host.png");
  a.set_avatar("a.jpg");
  CHECK(a.connect("127.0.0.1", 27970, "에이", "", false, err));
  CHECK(pump_until(pump, [&] { return a.joined() && a.room().seat[1].name == "에이"; }));
  CHECK(a.room().seat[0].avatar == "host.png" && a.room().seat[1].avatar == "a.jpg");
  CHECK(host.room().seat[1].avatar == "a.jpg");
  CHECK(b.connect("127.0.0.1", 27970, "비", "", true, err));  // 관전
  CHECK(pump_until(pump, [&] { return b.joined() && b.room().seat[1].avatar == "a.jpg"; }));
  host.close();
}

TEST_CASE("online: 방 규칙(포맷·繭の部屋)으로 방장이 게스트 덱을 검사하고, 규칙은 게스트에게도 보인다", "사용자 결정 2026-12-14(방 만들 때 규칙), docs/mayu-room.md") {
  std::string err;
  wxframe::Game hg(db()), g1(db());
  wxframe::OnlineHost host(db(), hg);
  wxframe::OnlineGuest a(db(), g1);
  auto pump = [&] {
    host.poll();
    a.poll();
  };
  CHECK(host.open(27960, "방장", "규칙방", "", err, true, 28960));
  host.set_rules("allstar", "official-2025-09-16", true);
  CHECK(a.connect("127.0.0.1", 27960, "에이", "", false, err));
  CHECK(pump_until(pump, [&] { return a.joined() && a.room().format == "allstar"; }));
  CHECK(a.room().mayu_id == "official-2025-09-16" && !a.room().mayu_name.empty());
  auto seat = [&]() -> const wxframe::SeatState& { return host.room().seat[1]; };
  // 포맷이 다른 덱
  a.send_deck(deck_text("WDK09_blue_umr"));
  CHECK(pump_until(pump, [&] { return !seat().problems.empty(); }));
  CHECK(!seat().deck_ok);
  // 올스타 금지 카드(幻水 シィラ)가 든 구축덱
  a.send_deck(deck_text("WD06_eldora"));
  CHECK(pump_until(pump, [&] {
    return std::any_of(seat().problems.begin(), seat().problems.end(), [](const std::string& p) { return p.find("繭の部屋") != std::string::npos; });
  }));
  CHECK(seat().problems.size() == 1 && !seat().deck_ok);
  // 繭の部屋 없음
  host.set_rules("allstar", "", true);
  a.send_deck(deck_text("WD06_eldora"));
  CHECK(pump_until(pump, [&] { return seat().deck_ok; }));
  host.close();
}

TEST_CASE("online: 게스트가 항복하면 방장 코어에서 게스트가 지고, 대전 중에 끊기면 끊긴 쪽이 진다", "docs/server-design.md 5") {
  std::string err;
  wxtest::DeckFile host_deck;
  CHECK(wxtest::load_deck(wxtest::data_dir() + "/decks/WXDi-D01_ancient_surprise.json", db(), host_deck, err));
  for (int disconnect = 0; disconnect < 2; ++disconnect) {
    wxframe::Game hg(db()), gg(db());
    wxframe::OnlineHost host(db(), hg);
    wxframe::OnlineGuest guest(db(), gg);
    const uint16_t port = static_cast<uint16_t>(27970 + disconnect);
    CHECK(host.open(port, "방장", "방", "", err, true, static_cast<uint16_t>(28970 + disconnect)));
    CHECK(guest.connect("127.0.0.1", port, "게스트", "", false, err));
    guest.send_deck(deck_text("WDK09_blue_umr"));
    auto pump = [&] {
      host.poll();
      guest.poll();
    };
    CHECK(pump_until(pump, [&] { return host.room().seat[1].deck_ok; }));
    guest.set_ready(true);
    CHECK(pump_until(pump, [&] { return host.can_start(); }));
    CHECK(host.start(host_deck, 7, err));
    CHECK(pump_until(pump, [&] { return gg.running() && (gg.request() || hg.request()); }));
    if (disconnect) guest.close();
    else guest.surrender();
    CHECK(pump_until(pump, [&] { return hg.ended(); }));
    CHECK(hg.winner() == 0 && hg.win_reason() == (disconnect ? WX_WIN_DISCONNECT : WX_WIN_SURRENDER));
    if (!disconnect) CHECK(pump_until(pump, [&] { return gg.ended() && gg.winner() == 0 && gg.has_record(); }));
    host.close();
    guest.close();
  }
}

TEST_CASE("online: 시간 제한 — 고를 차례인 사람만 줄고, 응답하면 +3초(3분 상한), 0이 되면 시간 초과로 진다", "docs/server-design.md 5(사용자 결정 2026-12-14)") {
  std::string err;
  wxtest::DeckFile host_deck;
  CHECK(wxtest::load_deck(wxtest::data_dir() + "/decks/WXDi-D01_ancient_surprise.json", db(), host_deck, err));
  wxframe::Game hg(db()), gg(db());
  wxframe::OnlineHost host(db(), hg);
  wxframe::OnlineGuest guest(db(), gg);
  int64_t t = 1000000;
  host.now_ms = [&] { return t; };
  CHECK(host.open(27980, "방장", "방", "", err, true, 28980));
  host.set_rules("", "", true, true);
  CHECK(guest.connect("127.0.0.1", 27980, "게스트", "", false, err));
  guest.send_deck(deck_text("WDK09_blue_umr"));
  auto pump = [&] {
    host.poll();
    guest.poll();
  };
  CHECK(pump_until(pump, [&] { return host.room().seat[1].deck_ok && guest.room().time_limit; }));
  guest.set_ready(true);
  CHECK(pump_until(pump, [&] { return host.can_start(); }));
  CHECK(host.start(host_deck, 3, err));
  CHECK(pump_until(pump, [&] { return hg.core_request() && host.clock().player >= 0 && guest.clock().on; }));
  const int p = host.clock().player;
  CHECK(host.clock().left_ms[0] == wxframe::kTurnTimeMs && host.clock().left_ms[1] == wxframe::kTurnTimeMs);
  t += 10000;
  pump();
  CHECK(host.clock().left_ms[p] == wxframe::kTurnTimeMs - 10000 && host.clock().left_ms[1 - p] == wxframe::kTurnTimeMs);
  CHECK(pump_until(pump, [&] { return guest.clock().left_ms[p] == wxframe::kTurnTimeMs - 10000; }));
  // 그 사람이 응답하면 +3초
  std::mt19937_64 rng(3);
  const size_t before = hg.record().steps.size();
  for (int a = 0; a < 300 && hg.record().steps.size() == before; ++a) {
    if (p == 0 && hg.request()) hg.respond(random_picks(*hg.request(), rng));
    else if (p == 1 && gg.request()) gg.respond(random_picks(*gg.request(), rng));
    pump();
  }
  CHECK(pump_until(pump, [&] { return hg.record().steps.size() > before; }));
  pump();
  CHECK(host.clock().left_ms[p] == wxframe::kTurnTimeMs - 10000 + wxframe::kResponseBonusMs);
  // 고를 차례인 사람이 3분을 넘기면 진다
  CHECK(pump_until(pump, [&] { return host.clock().player >= 0; }));
  const int q = host.clock().player;
  t += wxframe::kTurnTimeMs + 1000;
  pump();
  CHECK(hg.ended() && hg.winner() == 1 - q && hg.win_reason() == WX_WIN_TIMEOUT);
  CHECK(pump_until(pump, [&] { return gg.ended() && gg.win_reason() == WX_WIN_TIMEOUT; }));
  host.close();
  guest.close();
}
