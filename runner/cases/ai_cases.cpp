// 대전 AI(wx_ai.h) 케이스. 만든 요청 메시지를 넘겨 응답·재시도·결정론을 본다
#include <algorithm>
#include <set>
#include <string>
#include <vector>

#include "ai_match.h"
#include "field_model.h"
#include "fuzz.h"
#include "test.h"
#include "wx_ai.h"
#include "wx_api.h"

namespace {

void put(std::vector<uint8_t>& b, uint32_t v, int bytes) {
  for (int i = 0; i < bytes; ++i) b.push_back(static_cast<uint8_t>(v >> (8 * i)));
}

// MSG_REQUEST 하나. 선택지는 SELECT_CARDS면 handle, 그 외(YES_NO·SELECT_OPTION)는 값
std::vector<uint8_t> request(uint8_t type, uint8_t player, uint32_t min, uint32_t max,
                             const std::vector<uint32_t>& options, bool cancelable) {
  std::vector<uint8_t> b;
  put(b, 0, 4);
  put(b, WX_MSG_REQUEST, 2);
  put(b, type, 1);
  put(b, player, 1);
  put(b, WX_HINT_SELECT, 4);
  put(b, min, 4);
  put(b, max, 4);
  put(b, static_cast<uint32_t>(options.size()), 2);
  for (uint32_t o : options) {
    put(b, o, 4);
    if (type != WX_REQ_SELECT_CARDS) {
      put(b, 0, 4);
      put(b, 0, 4);
    }
  }
  put(b, cancelable ? 1 : 0, 1);
  put(b, 0, 4);
  put(b, 0, 4);
  const uint32_t size = static_cast<uint32_t>(b.size() - 4);
  for (int i = 0; i < 4; ++i) b[i] = static_cast<uint8_t>(size >> (8 * i));
  return b;
}

wxai* make_ai(uint64_t seed, uint8_t player = 0) {
  wxai_options o{};
  o.seed = seed;
  o.player = player;
  return wxai_create(&o);
}

}  // namespace

TEST_CASE("ai: 거부되면 다른 후보, 다 떨어지면 취소", "ai-design 1: 모든 요청에 합법 응답, 거부되면 다른 후보") {
  wxai* ai = make_ai(1);
  const auto m = request(WX_REQ_SELECT_CARDS, 0, 1, 1, {11, 12, 13}, true);
  wxai_on_message(ai, m.data(), m.size());
  std::set<uint32_t> seen;
  uint32_t picks[8];
  size_t n = 0;
  for (int i = 0; i < 3; ++i) {
    CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER);
    CHECK(n == 1);
    seen.insert(picks[0]);
  }
  CHECK(seen == std::set<uint32_t>({11, 12, 13}));  // 같은 응답을 두 번 내지 않는다
  CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_CANCEL);
  CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_GIVE_UP);
  CHECK(wxai_rejections(ai) == 3);
  // 새 요청이 오면 처음부터
  wxai_on_message(ai, m.data(), m.size());
  CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER);
  CHECK(wxai_rejections(ai) == 3);
  wxai_destroy(ai);
}

TEST_CASE("ai: 예/아니오는 0과 1, 개수는 최소~최대", "ai-design 8: 요청 종류마다 합법 응답") {
  wxai* ai = make_ai(2);
  const auto yn = request(WX_REQ_YES_NO, 0, 0, 0, {}, false);
  wxai_on_message(ai, yn.data(), yn.size());
  uint32_t picks[8];
  size_t n = 0;
  std::set<uint32_t> seen;
  while (wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER) {
    CHECK(n == 1 && picks[0] <= 1);
    seen.insert(picks[0]);
  }
  CHECK(seen.size() == 2);
  // 2~3장, 후보 4장: 모든 조합(4C2 + 4C3 = 10)을 한 번씩 내고 끝난다
  const auto sel = request(WX_REQ_SELECT_CARDS, 0, 2, 3, {21, 22, 23, 24}, false);
  wxai_on_message(ai, sel.data(), sel.size());
  std::set<std::vector<uint32_t>> combos;
  while (wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER) {
    CHECK(n >= 2 && n <= 3);
    std::vector<uint32_t> v(picks, picks + n);
    std::sort(v.begin(), v.end());
    combos.insert(v);
  }
  CHECK(combos.size() == 10);
  // SELECT_OPTION은 선택지 값으로 답한다
  const auto opt = request(WX_REQ_SELECT_OPTION, 0, 1, 1, {7}, false);
  wxai_on_message(ai, opt.data(), opt.size());
  CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER && n == 1 && picks[0] == 7);
  wxai_destroy(ai);
}

TEST_CASE("ai: 다른 플레이어의 요청에는 답하지 않음", "ai-design 1: AI는 플레이어 뷰만 본다") {
  wxai* ai = make_ai(3, 1);
  const auto m = request(WX_REQ_SELECT_CARDS, 0, 1, 1, {11}, false);
  wxai_on_message(ai, m.data(), m.size());
  uint32_t picks[4];
  size_t n = 0;
  CHECK(wxai_respond(ai, picks, 4, &n) == WXAI_NO_REQUEST);
  wxai_destroy(ai);
}

TEST_CASE("ai: 같은 시드면 같은 응답", "ai-design 1: 결정론") {
  const auto m = request(WX_REQ_SELECT_CARDS, 0, 0, 5, {1, 2, 3, 4, 5, 6, 7, 8}, false);
  std::vector<std::vector<uint32_t>> runs[2];
  for (auto& run : runs) {
    wxai* ai = make_ai(99);
    for (int i = 0; i < 20; ++i) {
      wxai_on_message(ai, m.data(), m.size());
      uint32_t picks[8];
      size_t n = 0;
      CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER);
      run.emplace_back(picks, picks + n);
    }
    wxai_destroy(ai);
  }
  CHECK(runs[0] == runs[1]);
}

TEST_CASE("ai: 실제 덱으로 AI 대 랜덤·AI 대 AI가 끝까지 간다", "ai-design 6: A1") {
  wxaimatch::Summary sum;
  std::string why;
  CHECK(wxaimatch::play(10, "WXDi-D01_ancient_surprise", "WDK09_blue_umr", false, 0, why, sum));
  CHECK(wxaimatch::play(11, "WDK09_blue_umr", "WXDi-D01_ancient_surprise", false, 1, why, sum));
  CHECK(wxaimatch::play(12, "WXDi-D01_ancient_surprise", "WDK09_blue_umr", true, 0, why, sum));
  CHECK(why.empty());
  CHECK(sum.requests > 0 && sum.turns > 0);
}

TEST_CASE("ai: 같은 시드면 같은 판", "ai-design 8: 같은 시드·같은 가중치 → 같은 판") {
  std::vector<uint8_t> view[2];
  for (auto& v : view) {
    wxaimatch::Summary sum;
    std::string why;
    CHECK(wxaimatch::play(20, "WXDi-D01_ancient_surprise", "WDK09_blue_umr", true, 0, why, sum, &v));
  }
  CHECK(!view[0].empty() && view[0] == view[1]);
}

TEST_CASE("ai: 점수 함수 v0이 구축덱으로 랜덤 상대를 이긴다", "ai-design 6: A2 (구축덱 풀 1000판 94.9%의 회귀 확인)") {
  wxaimatch::Options o;
  o.games = 30;
  o.seed = 300;
  o.built_only = true;
  const auto s = wxaimatch::run(o);
  CHECK(s.failed == 0);
  CHECK(s.ai_wins >= 25);
}

namespace {

// 테스트 모드 대전에 카드를 놓고 P0 AI에게 P0 뷰 메시지 + UPDATE를 넘긴다(러너 --ai와 같은 길)
struct AiBoard {
  wx_duel* duel = nullptr;
  wxai* ai = nullptr;
  std::vector<uint32_t> deck;
  wxframe::FieldModel mirror;

  explicit AiBoard(std::vector<uint32_t> deck_list, const char* weights = nullptr) : deck(std::move(deck_list)) {
    wx_duel_options o{};
    o.schema_version = WX_SCHEMA_VERSION;
    o.seed = 1;
    o.flags = WX_FLAG_TEST_MODE;
    o.first_player = 0;
    o.card_reader = wxfuzz::read_real_card;
    o.script_reader = wxfuzz::read_real_script;
    wx_create_duel(&o, &duel);
    wxai_options ao{};
    ao.player = 0;
    ao.card_reader = wxfuzz::read_real_card;
    ao.text_reader = [](void*, uint32_t cid) { return wxfuzz::real_db().ability_ja(cid).c_str(); };
    ao.deck = deck.data();
    ao.n_deck = deck.size();
    ao.weights_json = weights;
    ai = wxai_create(&ao);
  }
  ~AiBoard() {
    wxai_destroy(ai);
    wx_destroy_duel(duel);
  }
  uint16_t zone(uint8_t owner, const char* name) {
    for (size_t z = 0; z < wx_zone_count(duel); ++z) {
      char n[64] = "";
      uint8_t o = 0;
      if (wx_query_zone_info(duel, static_cast<uint16_t>(z), n, sizeof n, &o, nullptr) == WX_OK && o == owner &&
          std::string(n) == name)
        return static_cast<uint16_t>(z);
    }
    return 0xFFFF;
  }
  uint32_t put(uint32_t cid, uint8_t owner, const char* z) {
    uint32_t h = 0;
    wx_test_add_card(duel, cid, owner, zone(owner, z), &h);
    return h;
  }
  // 메인 페이즈 요청까지 진행하고 AI에게 넘긴다
  void begin(uint8_t turn_player) {
    wx_test_begin(duel, turn_player, WX_PHASE_MAIN, 0);
    for (int i = 0; i < 50 && wx_process(duel) == WX_CONTINUE; ++i) {
    }
    std::vector<uint8_t> buf(wx_get_messages(duel, 0, nullptr, 0));
    wx_get_messages(duel, 0, buf.data(), buf.size());
    wxai_on_messages(ai, buf.data(), buf.size());
    for (size_t pos = 0; pos + 6 <= buf.size();) {
      const size_t size = buf[pos] | buf[pos + 1] << 8 | buf[pos + 2] << 16 | static_cast<size_t>(buf[pos + 3]) << 24;
      mirror.apply(buf.data() + pos, 4 + size);
      pos += 4 + size;
    }
    const auto upd = mirror.make_update(duel, 0);
    if (!upd.empty()) wxai_on_message(ai, upd.data(), upd.size());
  }
};

}  // namespace

TEST_CASE("ai: 위협 점수 — 트래시를 쓰는 덱에게만 ヘルボロス가 더 위협", "ai-design 3-5, 8: 트래시 덱과 아닌 덱이 같은 ヘルボロス(WX12-023)에 다른 점수") {
  constexpr uint32_t kHellboros = 2549, kVanilla = 1860, kLrig3 = 255;  // 2549: 対戦相手のトラッシュ…能力を失い
  double diff[2] = {};
  for (int trash_deck = 0; trash_deck < 2; ++trash_deck) {
    AiBoard b(std::vector<uint32_t>(40, trash_deck ? kHellboros : kVanilla));  // 2549는 「あなたのトラッシュから」를 쓴다
    b.put(kLrig3, 0, "lrig_center");
    b.put(kLrig3, 1, "lrig_center");
    const uint32_t hell = b.put(kHellboros, 1, "signi_left");
    const uint32_t big = b.put(kVanilla, 1, "signi_center");
    wx_test_set_power(b.duel, big, 17000);  // 몸값: ヘルボロス 15000·Lv5, 이쪽 17000·Lv4 → 이쪽이 1 높다
    b.begin(0);
    diff[trash_deck] = wxai_debug_threat(b.ai, hell) - wxai_debug_threat(b.ai, big);
  }
  CHECK(diff[0] < 0);  // 트래시를 안 쓰는 덱: 그냥 파워 낮은 시그니
  CHECK(diff[1] > 0);  // 트래시 덱: 최우선 제거 대상
}

TEST_CASE("ai: 유효 리미트 — 상대 リワト 레벨 5가 있으면 1 줄어든다", "ai-design 8: 유효 리미트, WX22-002 【常】(対戦相手のターンの間…リミットは１減る)") {
  constexpr uint32_t kRiwato5 = 3228, kLrig3 = 255;  // 255: 레벨 3, 리미트 8
  int limit[2] = {};
  for (int riwato = 0; riwato < 2; ++riwato) {
    AiBoard b(std::vector<uint32_t>(40, 1860));
    b.put(kLrig3, 0, "lrig_center");
    b.put(riwato ? kRiwato5 : kLrig3, 1, "lrig_center");
    b.begin(0);  // 내 턴 = リワト 쪽의 상대 턴
    limit[riwato] = wxai_debug_limit(b.ai);
  }
  CHECK(limit[0] == 8);
  CHECK(limit[1] == 7);
}

TEST_CASE("ai: 가중치 파일이 기본값을 덮는다", "ai-design 9: weights.json") {
  // 제약값 가중치를 0으로 하면 트래시 덱에게도 ヘルボロス는 그냥 몸값
  AiBoard b(std::vector<uint32_t>(40, 2549), R"({"generation": 3, "weights": {"threat_restrict": 0}})");
  b.put(255, 0, "lrig_center");
  b.put(255, 1, "lrig_center");
  const uint32_t hell = b.put(2549, 1, "signi_left");
  const uint32_t big = b.put(1860, 1, "signi_center");
  wx_test_set_power(b.duel, big, 17000);
  b.begin(0);
  CHECK(wxai_debug_threat(b.ai, hell) < wxai_debug_threat(b.ai, big));
}
