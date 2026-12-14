// 전용 서버(frame/server.cpp): 같은 프로세스에서 127.0.0.1로 서버·게스트 둘·방 목록을 잇는다(docs/server-design.md 3)
#include <algorithm>
#include <functional>
#include <random>

#include "server.h"
#include "test.h"

namespace {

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

bool pump_until(const std::function<void()>& pump, const std::function<bool()>& cond, int limit = 3000) {
  for (int i = 0; i < limit; ++i) {
    if (cond()) return true;
    pump();
  }
  return cond();
}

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

}  // namespace

TEST_CASE("server: 방 목록 → 방 만들기(규칙) → 들어가기 → 둘 다 준비하면 서버가 시작 → 끝나면 리플레이, 방으로, 다 나가면 방이 사라진다",
          "docs/server-design.md 3·4(사용자 결정 2026-12-14)") {
  std::string err;
  int64_t t = 1000000;
  wxframe::Server srv(db());
  srv.seed = [] { return uint64_t{9}; };
  srv.now_ms = [&] { return t; };
  CHECK(srv.open(27990, err, true));
  wxframe::ServerBrowser browser;
  wxframe::Game ga(db()), gb(db());
  wxframe::OnlineGuest a(db(), ga), b(db(), gb);
  auto pump = [&] {
    srv.poll();
    a.poll();
    b.poll();
    browser.poll();
  };
  // 처음엔 방이 없다
  CHECK(browser.refresh("127.0.0.1", 27990, err));
  CHECK(pump_until(pump, [&] { return !browser.busy(); }));
  CHECK(browser.rooms().empty() && browser.status.empty());
  // A가 방을 만든다(올스타, 繭の部屋 없음, 시간 제한)
  a.create_server_room("서버방", "", "allstar", "", true, true);
  CHECK(a.connect("127.0.0.1", 27990, "에이", "", false, err));
  a.send_deck(deck_text("WD06_eldora"));
  CHECK(pump_until(pump, [&] { return a.joined() && a.room().dedicated && a.room().seat[0].name == "에이"; }));
  CHECK(a.room().format == "allstar" && a.room().time_limit && srv.room_count() == 1);
  // 목록에 보인다
  CHECK(browser.refresh("127.0.0.1", 27990, err));
  CHECK(pump_until(pump, [&] { return !browser.busy(); }));
  CHECK(browser.rooms().size() == 1);
  const wxframe::ServerRoomInfo room = browser.rooms()[0];
  CHECK(room.name == "서버방" && room.players == 1 && room.format == "allstar" && room.time_limit && !room.in_duel);
  // 없는 방에는 못 들어간다
  {
    wxframe::Game gx(db());
    wxframe::OnlineGuest x(db(), gx);
    x.enter_server_room(room.id + 100);
    CHECK(x.connect("127.0.0.1", 27990, "엑스", "", false, err));
    CHECK(pump_until([&] { pump(); x.poll(); }, [&] { return !x.connected() && !x.connecting(); }));
    CHECK(!x.joined());
  }
  // B가 들어간다. 둘 다 준비하면 서버가 시작한다(방장이 없다)
  b.enter_server_room(room.id);
  CHECK(b.connect("127.0.0.1", 27990, "비", "", false, err));
  b.send_deck(deck_text("WD05_ulith"));
  CHECK(pump_until(pump, [&] { return a.room().seat[1].name == "비" && a.room().seat[0].deck_ok && a.room().seat[1].deck_ok; }));
  a.set_ready(true);
  b.set_ready(true);
  CHECK(pump_until(pump, [&] { return ga.running() && gb.running(); }));
  CHECK(ga.seat() == 0 && gb.seat() == 1);
  // 끝까지 무작위로
  std::mt19937_64 rng(9);
  for (int steps = 0, idle = 0; steps < 200000 && !(ga.ended() && gb.ended()); ++steps) {
    pump();
    if (ga.request()) ga.respond(random_picks(*ga.request(), rng)), idle = 0;
    else if (gb.request()) gb.respond(random_picks(*gb.request(), rng)), idle = 0;
    else if (++idle > 5000) break;
  }
  CHECK(ga.ended() && gb.ended() && ga.winner() == gb.winner());
  CHECK(pump_until(pump, [&] { return ga.has_record() && gb.has_record(); }));
  CHECK(ga.record().steps.size() == gb.record().steps.size() && ga.record().seed == 9);
  // 잠시 뒤 방으로
  t += 3000;
  CHECK(pump_until(pump, [&] { return !ga.running() && !gb.running() && !a.room().in_duel; }));
  // 다 나가면 방이 사라진다
  a.close();
  b.close();
  CHECK(pump_until(pump, [&] { return srv.room_count() == 0; }));
  srv.close();
}
