// 리플레이(data/replay.cpp, frame/game.cpp): 기록 → 저장 → 불러오기 → 재생하면 같은 판(설계: 리플레이 = 덱 + 시드 + 응답 기록)
#include <algorithm>
#include <filesystem>
#include <random>

#include "game.h"
#include "replay.h"
#include "test.h"

TEST_CASE("replay: 무작위 판을 기록해 다시 돌리면 같은 판(되돌리기·취소 포함)", "설계: 리플레이, ai-design A5a") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  wxtest::DeckFile d1, d2;
  std::string err;
  CHECK(wxtest::load_deck(std::string(WX_CASES_DIR) + "/decks/WD23_aya.json", db, d1, err));
  CHECK(wxtest::load_deck(wxtest::data_dir() + "/decks/WXDi-D01_ancient_surprise.json", db, d2, err));
  const std::string path = (std::filesystem::temp_directory_path() / "wxcore_replay_case.json").string();
  for (uint64_t seed = 11; seed <= 13; ++seed) {
    wxframe::Game g(db);
    CHECK(g.start(d1, d2, seed, true, err));
    std::mt19937_64 rng(seed);
    int undos = 0;
    for (int steps = 0; !g.ended() && g.request() && steps < 3000; ++steps) {
      const wxframe::Request r = *g.request();
      bool done = false;
      for (int attempt = 0; attempt < 300 && !done; ++attempt) {
        std::vector<uint32_t> picks;
        if (r.type == WX_REQ_YES_NO) {
          picks = {static_cast<uint32_t>(rng() % 2)};
        } else {
          for (const auto& o : r.options) picks.push_back(o.value);
          std::shuffle(picks.begin(), picks.end(), rng);
          const uint32_t hi = std::min<uint32_t>(r.max, static_cast<uint32_t>(picks.size())), lo = std::min(r.min, hi);
          picks.resize(lo + static_cast<uint32_t>(rng() % (hi - lo + 1)));
        }
        done = g.respond(picks);
      }
      if (!done && !(r.cancelable && g.cancel())) break;
      if (rng() % 40 == 0 && g.undo()) ++undos;
    }
    const bool ended = g.ended();
    const int winner = g.winner();
    wxtest::Replay rec = g.record();
    rec.winner = winner;
    CHECK(wxtest::save_replay(path, rec, err));
    wxtest::Replay back;
    CHECK(wxtest::load_replay(path, back, err));
    CHECK(back.seed == seed && back.steps.size() == rec.steps.size());
    wxframe::Game h(db);
    CHECK(h.start_replay(back, err));
    while (h.replay_step()) {}
    CHECK(h.replay_pos() == back.steps.size());
    CHECK(h.ended() == ended);
    CHECK(h.winner() == winner);
    std::printf("    시드 %llu: 응답 %zu, 되돌리기 %d, 승자 %d\n", static_cast<unsigned long long>(seed), rec.steps.size(), undos, winner);
  }
  std::filesystem::remove(path);
}

TEST_CASE("replay: 항복으로 끝난 판도 기록되고, 다시 돌리면 같은 곳에서 같은 결과", "docs/server-design.md 5(wx_surrender)") {
  wxtest::CardDb db;
  CHECK(db.open(wxtest::data_dir() + "/wixoss.db"));
  wxtest::DeckFile d1, d2;
  std::string err;
  CHECK(wxtest::load_deck(std::string(WX_CASES_DIR) + "/decks/WD23_aya.json", db, d1, err));
  CHECK(wxtest::load_deck(wxtest::data_dir() + "/decks/WXDi-D01_ancient_surprise.json", db, d2, err));
  wxframe::Game g(db);
  CHECK(g.start(d1, d2, 5, false, err));
  // 처음 요청 몇 개에 첫 선택지로 답하고 P1이 항복
  for (int i = 0; i < 5 && g.request(); ++i) {
    const wxframe::Request r = *g.request();
    std::vector<uint32_t> picks;
    for (uint32_t k = 0; k < std::max<uint32_t>(r.min, r.type == WX_REQ_YES_NO ? 1 : 0) && k < r.options.size(); ++k) picks.push_back(r.options[k].value);
    if (r.type == WX_REQ_YES_NO) picks = {0};
    g.respond(picks);
  }
  CHECK(g.surrender(0, WX_WIN_SURRENDER));
  CHECK(g.ended() && g.winner() == 1 && g.win_reason() == WX_WIN_SURRENDER);
  CHECK(!g.surrender(1, WX_WIN_SURRENDER));  // 이미 끝났다
  CHECK(!g.record().steps.empty() && g.record().steps.back().surrender == 0);
  wxtest::Replay back;
  CHECK(wxtest::parse_replay(wxtest::replay_to_text(g.record()), back, err));
  CHECK(back.steps.back().surrender == 0 && back.steps.back().reason == WX_WIN_SURRENDER);
  wxframe::Game h(db);
  CHECK(h.start_replay(back, err));
  while (h.replay_step()) {}
  CHECK(h.replay_pos() == back.steps.size() && h.ended() && h.winner() == 1 && h.win_reason() == WX_WIN_SURRENDER);
}
