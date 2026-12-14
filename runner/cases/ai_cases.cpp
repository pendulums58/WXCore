// 대전 AI(wx_ai.h) 케이스. 만든 요청 메시지를 넘겨 응답·재시도·결정론을 본다
#include <algorithm>
#include <cmath>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <map>
#include <set>
#include <string>
#include <vector>

#include "../../ai/src/ai_model.h"
#include "../../ai/src/ai_nn.h"
#include "../../ai/src/ai_request.h"
#include "ai_match.h"
#include "gbdt.h"
#include "train.h"
#include "value.h"
#include "nn.h"
#include "field_model.h"
#include "fuzz.h"
#include "test.h"
#include "ai_props_reader.h"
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

  explicit AiBoard(std::vector<uint32_t> deck_list, const char* weights = nullptr, const char* executor = nullptr,
                   const char* card_values = nullptr, const char* action_tags = nullptr, const char* action_model = nullptr)
      : deck(std::move(deck_list)) {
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
    ao.props_reader = [](void*, uint32_t cid) { return wxtest::ai_props(wxfuzz::real_db(), cid); };
    ao.deck = deck.data();
    ao.n_deck = deck.size();
    ao.weights_json = weights;
    ao.executor_lua = executor;
    ao.executor_name = "case";
    ao.card_values_json = card_values;
    ao.action_tags_json = action_tags;
    ao.action_model_json = action_model;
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
  void begin(uint8_t turn_player, uint32_t phase = WX_PHASE_MAIN) {
    wx_test_begin(duel, turn_player, phase, 0);
    process();
    feed();
  }
  void process() {
    for (int i = 0; i < 50 && wx_process(duel) == WX_CONTINUE; ++i) {
    }
  }
  // P1의 행동 창(어택 전 창 등)은 끝내기(늘 마지막 선택지)로 넘긴다
  void pass_p1() {
    for (int k = 0; k < 10; ++k) {
      std::vector<uint8_t> buf(wx_get_messages(duel, 1, nullptr, 0));
      wx_get_messages(duel, 1, buf.data(), buf.size());
      uint32_t n = 0;
      bool p1_action = false;
      for (size_t pos = 0; pos + 6 <= buf.size();) {
        const uint8_t* m = buf.data() + pos;
        const size_t size = m[0] | m[1] << 8 | m[2] << 16 | static_cast<size_t>(m[3]) << 24;
        if ((m[4] | m[5] << 8) == WX_MSG_REQUEST) {
          p1_action = m[6] == WX_REQ_SELECT_ACTION && m[7] == 1;
          n = m[20] | m[21] << 8;
        }
        pos += 4 + size;
      }
      if (!p1_action || n == 0) return;
      const uint32_t end = n - 1;
      wx_set_response(duel, &end, 1);
      process();
    }
  }
  // P0 뷰 메시지와 UPDATE를 AI에게
  void feed() {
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
    // 마지막 행동 요청의 선택지(종류·카드)
    for (size_t pos = 0; pos + 6 <= buf.size();) {
      const uint8_t* m = buf.data() + pos;
      const size_t size = m[0] | m[1] << 8 | m[2] << 16 | static_cast<size_t>(m[3]) << 24;
      if ((m[4] | m[5] << 8) == WX_MSG_REQUEST && m[6] == WX_REQ_SELECT_ACTION) {
        act_kinds.clear();
        act_handles.clear();
        const size_t n = m[20] | m[21] << 8;
        for (size_t i = 0; i < n; ++i) {
          const uint8_t* o = m + 22 + i * 15;  // u8 kind + u32 handle + u16 zone + u32 effect + u32 desc
          act_kinds.push_back(o[0]);
          act_handles.push_back(o[1] | o[2] << 8 | o[3] << 16 | static_cast<uint32_t>(o[4]) << 24);
        }
      }
      pos += 4 + size;
    }
  }
  std::vector<uint8_t> act_kinds;
  std::vector<uint32_t> act_handles;
  // AI가 고른 행동의 카드(카드 없는 행동이면 0)와 종류
  std::pair<uint8_t, uint32_t> ai_action() {
    uint32_t picks[8];
    size_t n = 0;
    if (wxai_respond(ai, picks, 8, &n) != WXAI_ANSWER || n != 1 || picks[0] >= act_kinds.size()) return {0xFF, 0};
    return {act_kinds[picks[0]], act_handles[picks[0]]};
  }
  bool offers(uint32_t handle) const {
    return std::find(act_handles.begin(), act_handles.end(), handle) != act_handles.end();
  }
};

}  // namespace

TEST_CASE("ai: 위협 점수 — 트래시를 쓰는 덱에게만 ヘルボロス가 더 위협", "ai-design 3-5, 8: 트래시 덱과 아닌 덱이 같은 ヘルボロス(WX12-023)에 다른 점수") {
  constexpr uint32_t kHellboros = 2549, kVanilla = 1860, kLrig3 = 255, kLrig5 = 3228;  // 2549: 対戦相手のトラッシュ…能力を失い
  double diff[2] = {};
  for (int trash_deck = 0; trash_deck < 2; ++trash_deck) {
    AiBoard b(std::vector<uint32_t>(40, trash_deck ? kHellboros : kVanilla));  // 2549는 「あなたのトラッシュから」를 쓴다
    b.put(kLrig3, 0, "lrig_center");
    b.put(kLrig5, 1, "lrig_center");  // 상대 시그니(레벨 4·5)가 룰로 트래시되지 않게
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
  b.put(3228, 1, "lrig_center");
  const uint32_t hell = b.put(2549, 1, "signi_left");
  const uint32_t big = b.put(1860, 1, "signi_center");
  wx_test_set_power(b.duel, big, 17000);
  b.begin(0);
  CHECK(wxai_debug_threat(b.ai, hell) < wxai_debug_threat(b.ai, big));
}

namespace {

// 킬각 판: 내 업 시그니 2체가 모두 막혀 있다. 상대 패 1장(루리그 어택은 가드될 수 있다), 상대 라이프 opp_life장.
// 내 루리그 덱에 레이즈・オブ・エッジ(1면 비움)와 ロココ・バウンダリー(2면 비움). AI가 고르는 행동
struct LethalBoard : AiBoard {
  uint32_t one = 0, two = 0;
  explicit LethalBoard(int opp_life) : AiBoard(std::vector<uint32_t>(40, 414)) {
    constexpr uint32_t kLrig3 = 255, kWhite = 414, kVanilla = 411;  // 411: 레벨 3(상대 루리그 레벨 이하)
    put(kLrig3, 0, "lrig_center");
    put(kLrig3, 1, "lrig_center");
    put(kWhite, 0, "signi_left");
    put(kWhite, 0, "signi_center");
    put(kVanilla, 1, "signi_right");   // 내 시그니 좌의 정면
    put(kVanilla, 1, "signi_center");
    put(kVanilla, 1, "hand");
    for (int i = 0; i < opp_life; ++i) put(kVanilla, 1, "life_cloth");
    for (int i = 0; i < 5; ++i) put(kWhite, 0, "life_cloth");
    for (int i = 0; i < 8; ++i) put(kWhite, 0, "ena");
    one = put(1065, 0, "lrig_deck");  // レイズ・オブ・エッジ: 상대 시그니 1체를 트래시에
    two = put(408, 0, "lrig_deck");   // ロココ・バウンダリー: 상대 시그니 2체까지 패로
    begin(0);
  }
};

}  // namespace

TEST_CASE("ai: 킬각에 1면이 모자라면 1면짜리 아츠를 쓴다(2면짜리는 아낀다)", "ai-design 3-1: 킬각, 사용자 피드백 2026-12-03") {
  LethalBoard b(0);  // 라이프 0: 한 번 더 맞으면 진다. 루리그 어택은 가드될 수 있어 시그니 1체가 뚫려야 한다
  CHECK(b.offers(b.one) && b.offers(b.two));
  const auto [kind, h] = b.ai_action();
  CHECK(kind == WX_ACT_USE && h == b.one);
}

TEST_CASE("ai: 킬각에 2면이 모자라면 2면짜리 아츠를 쓴다", "ai-design 3-1: 킬각") {
  LethalBoard b(1);  // 라이프 1: 두 번 맞아야 한다
  const auto [kind, h] = b.ai_action();
  CHECK(kind == WX_ACT_USE && h == b.two);
}

TEST_CASE("ai: 킬각이 아니면 상대 시그니를 치우는 아츠도 아낀다", "사용자 피드백 2026-12-03: 아츠를 쓸 수 있으면 거의 늘 쓴다") {
  LethalBoard b(5);
  CHECK(b.offers(b.one));
  const auto [kind, h] = b.ai_action();
  CHECK(kind != WX_ACT_USE);
}

TEST_CASE("ai: 아츠 효과 프로필 — 비움·다운·파워 감소·조건", "ai-design 3-1: 아츠 효과 프로필") {
  AiBoard b(std::vector<uint32_t>(40, 414));
  auto desc = [&](uint32_t cid) {
    char buf[256];
    wxai_debug_arts(b.ai, cid, buf, sizeof buf);
    return std::string(buf);
  };
  CHECK(desc(1065) == "비움×1");                 // レイズ・オブ・エッジ
  CHECK(desc(408) == "비움×2");                  // ロココ・バウンダリー
  CHECK(desc(448) == "다운×2");                  // ドント・ムーブ: 면은 남는다
  CHECK(desc(510) == "비움(전체)");              // 孤立無炎
  CHECK(desc(26) == "상대 시그니에 안 걸림");    // ドロー・ツー
}

TEST_CASE("ai: 이번 턴 어택 금지뿐인 아츠는 내 턴에 쓰지 않는다(카드 점수표가 높아도)", "사용자 관전 2026-12-03: 타마가 ナンバー・バインド를 자기 턴에 썼다") {
  std::string cv = "{\"shrink\": 30, \"cells\": {";
  // 같은 종류(사용) 평균 대비라 비교할 다른 칸(ドロー・ツー)도 둔다
  for (int sit = 0; sit < 6; ++sit)
    cv += (sit ? ", " : "") + std::string("\"1055.3.") + std::to_string(sit) + "\": [1000, 1000], \"26.3." + std::to_string(sit) + "\": [1000, 0]";
  cv += "}}";
  AiBoard b(std::vector<uint32_t>(40, 414), "{\"weights\": {\"card_value\": 240, \"card_value_opp\": 240}}", nullptr, cv.c_str());
  auto desc = [&](uint32_t cid) {
    char buf[256];
    wxai_debug_arts(b.ai, cid, buf, sizeof buf);
    return std::string(buf);
  };
  CHECK(desc(1055).find("[내 턴 무효]") != std::string::npos);  // ナンバー・バインド: 코스트 감소 문장 + 이번 턴 어택 금지
  CHECK(desc(14).find("[내 턴 무효]") != std::string::npos);    // バロック・ディフェンス
  CHECK(desc(134).find("[내 턴 무효]") == std::string::npos);   // ロマネ・ディフェンス: 패 버리고 뽑기도 한다
  CHECK(desc(448).find("[내 턴 무효]") == std::string::npos);   // ドント・ムーブ: 다운
  b.put(255, 0, "lrig_center");  // 흰색 레벨 3 タマ
  b.put(255, 1, "lrig_center");
  for (const char* z : {"signi_left", "signi_center", "signi_right"}) b.put(414, 0, z);  // 시그니 3체: 코스트 0
  b.put(411, 1, "signi_center");
  const uint32_t nb = b.put(1055, 0, "lrig_deck");
  b.begin(0, WX_PHASE_ATTACK);  // 내 턴 어택 전 창(ナンバー・バインド는 어택 페이즈 아츠)
  CHECK(b.offers(nb));
  const auto [kind, h] = b.ai_action();
  CHECK(h != nb);
}

TEST_CASE("ai: 상대 어택으로 지게 되면 방어 창에서 막는 아츠를 쓴다", "ai-design 3-1: 위기") {
  // 상대 턴 어택 페이즈. 상대 업 시그니 2체의 정면(내 시그니 존)이 비었고 내 라이프는 0, 가드 없음
  for (int danger = 0; danger < 2; ++danger) {
    AiBoard b(std::vector<uint32_t>(40, 414));
    b.put(451, 0, "lrig_center");  // 파랑 레벨 3(아츠는 센터 루리그와 같은 색)
    b.put(255, 1, "lrig_center");
    b.put(411, 1, "signi_left");  // 레벨 3(상대 루리그 레벨 이하)
    b.put(411, 1, "signi_center");
    if (!danger)
      for (int i = 0; i < 5; ++i) b.put(414, 0, "life_cloth");
    for (int i = 0; i < 8; ++i) b.put(459, 0, "ena");  // 파랑(ドント・ムーブ의 《青》×3)
    const uint32_t stop = b.put(448, 0, "lrig_deck");  // ドント・ムーブ: 상대 시그니 2체까지 다운
    // 상대(P1)의 어택 전 창(있으면)을 넘기면 내 방어 창
    wx_test_begin(b.duel, 1, WX_PHASE_ATTACK, 0);
    b.process();
    b.pass_p1();
    b.feed();
    CHECK(b.offers(stop));
    const auto [kind, h] = b.ai_action();
    if (danger) CHECK(kind == WX_ACT_USE && h == stop);
    else CHECK(kind != WX_ACT_USE);
  }
}

TEST_CASE("ai: executor 가산점이 행동 점수에 더해진다(학습 파일 x.<이름>이 그 크기를 바꾼다)", "ai-design 3-3: executor는 가산점(사용자와 정함 2026-12-03)") {
  // 메인에서 「끝내기」에 가산점: 시그니를 낼 수 있어도 끝낸다. 가산점을 0으로 하면 시그니를 낸다
  const char* exec = R"(
function on_request(r, s)
  if r.hint ~= HINT_MAIN then return end
  for i, o in ipairs(r.options) do
    if o.kind == ACT_END then s:prefer(i, "case.end_now", 100) end
  end
end)";
  for (int off = 0; off < 2; ++off) {
    AiBoard b(std::vector<uint32_t>(40, 414), off ? R"({"weights": {"x.case.end_now": 0}})" : nullptr, exec);
    CHECK(std::string(wxai_error(b.ai)).empty());
    b.put(255, 0, "lrig_center");
    b.put(255, 1, "lrig_center");
    b.put(414, 0, "hand");
    b.begin(0);
    const auto [kind, h] = b.ai_action();
    if (off) CHECK(kind == WX_ACT_PLAY_SIGNI);
    else CHECK(kind == WX_ACT_END);
  }
}

TEST_CASE("ai: 판단 보기 — 낸 답의 선택지별 점수 나눔(고른 것이 합계 최고, executor 가산점은 exec 칸)", "AI 로드맵 1(시안 2026-12-09): 왜 그걸 골랐나 보기") {
  const char* exec = R"(
function on_request(r, s)
  if r.hint ~= HINT_MAIN then return end
  for i, o in ipairs(r.options) do
    if o.kind == ACT_END then s:prefer(i, "case.end_now", 100) end
  end
end)";
  AiBoard b(std::vector<uint32_t>(40, 414), nullptr, exec);
  b.put(255, 0, "lrig_center");
  b.put(255, 1, "lrig_center");
  b.put(414, 0, "hand");
  b.begin(0);
  CHECK(wxai_explain(b.ai, nullptr, 0) == 0);  // 아직 답하지 않았다
  const auto [kind, h] = b.ai_action();
  CHECK(kind == WX_ACT_END);
  std::vector<wxai_explain_row> rows(wxai_explain(b.ai, nullptr, 0));
  CHECK(rows.size() == b.act_kinds.size());
  CHECK(wxai_explain(b.ai, rows.data(), rows.size()) == rows.size());
  int picked = 0;
  double best = -1e18;
  for (const auto& e : rows) best = std::max(best, e.total);
  for (const auto& e : rows) {
    CHECK(e.option < b.act_kinds.size());
    if (!e.picked) continue;
    ++picked;
    CHECK(b.act_kinds[e.option] == WX_ACT_END);
    CHECK(e.exec == 100);
    CHECK(e.total == best);
    CHECK(e.total - (e.rule + e.table + e.combo + e.model + e.exec) < 0.02);  // 나머지는 같은 점수 무작위
  }
  CHECK(picked == 1);
}

TEST_CASE("ai: executor 오류는 알리고 그 요청은 점수 함수가 답한다", "ai-design 1: 모든 요청에 합법 응답") {
  AiBoard bad(std::vector<uint32_t>(40, 414), nullptr, "function on_request(r, s) error('boom') end");
  bad.put(255, 0, "lrig_center");
  bad.put(255, 1, "lrig_center");
  bad.put(414, 0, "hand");
  bad.begin(0);
  const auto [kind, h] = bad.ai_action();
  CHECK(kind != 0xFF);                                     // 그래도 답한다
  CHECK(std::string(wxai_error(bad.ai)).find("boom") != std::string::npos);
  AiBoard broken(std::vector<uint32_t>(40, 414), nullptr, "this is not lua");
  CHECK(!std::string(wxai_error(broken.ai)).empty());     // 로드 오류
}

TEST_CASE("ai: 학습 1세대(작은 설정) — 가중치 파일·세대 번호·보고서를 쓰고 이어서 돈다", "ai-design 8: 1세대짜리 작은 설정으로 저장·이어 하기·보고서") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_train_case";
  std::error_code ec0;
  std::filesystem::remove_all(dir, ec0);
  std::filesystem::create_directories(dir);
  wxtrain::Options o;
  o.generations = 1;
  o.pairs = 1;
  o.games = 4;
  o.validate = 4;
  o.pool = "WXDi-D01";
  o.weights = (dir / "w.json").string();
  o.reports = (dir / "reports").string();
  auto read = [&] {
    std::ifstream f(o.weights);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  wxtrain::run(o);  // 채택 여부는 판 결과에 달렸다. 저장·세대 번호·보고서만 본다
  const std::string w = read();
  CHECK(w.find("\"generation\": 1") != std::string::npos);
  CHECK(w.find("\"act_signi\"") != std::string::npos);
  CHECK(std::filesystem::exists(dir / "reports" / "gen-1.md"));
  // 이어 하기: 다음 세대는 2
  wxtrain::run(o);  // 채택 여부는 판 결과에 달렸다. 저장·세대 번호·보고서만 본다
  CHECK(read().find("\"generation\": 2") != std::string::npos);
  CHECK(std::filesystem::exists(dir / "reports" / "gen-2.md"));
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
}

TEST_CASE("ai: 초반 에나 차지는 지금 못 내는 고레벨 시그니부터(장을 채울 레벨 1은 남긴다)", "사용자 관전 2026-12-03: Lv4를 남기고 Lv1을 차지해 장을 못 채웠다") {
  for (int center_lv3 = 0; center_lv3 < 2; ++center_lv3) {
    AiBoard b(std::vector<uint32_t>(40, 414));
    b.put(center_lv3 ? 255 : 1402, 0, "lrig_center");  // 255: 레벨 3 タマ, 1402: 레벨 1 タマ
    b.put(255, 1, "lrig_center");
    const uint32_t lv1 = b.put(414, 0, "hand");   // 레벨 1
    const uint32_t lv4 = b.put(1860, 0, "hand");  // 레벨 4
    b.begin(0, WX_PHASE_ENA);
    uint32_t picks[8];
    size_t n = 0;
    CHECK(wxai_respond(b.ai, picks, 8, &n) == WXAI_ANSWER && n == 1);
    if (center_lv3) CHECK(picks[0] == lv1);  // 센터 레벨 3: 레벨 4는 다음에 낼 카드라 남긴다
    else CHECK(picks[0] == lv4);             // 센터 레벨 1: 레벨 4는 당장 못 낸다
  }
}

TEST_CASE("ai: 판 평가 함수 V 학습(작은 설정) — 파일·보고서를 쓰고 이어서 학습한다", "ai-design 3-4b: TD 학습") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_value_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  wxvalue::Options o;
  o.games = 3;
  o.holdout = 2;
  o.pool = "WXDi-D01";
  o.out = (dir / "v.json").string();
  o.report = (dir / "v.md").string();
  CHECK(wxvalue::run(o) == 3);
  auto read = [&] {
    std::ifstream f(o.out);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  CHECK(read().find("\"games\": 3") != std::string::npos);
  CHECK(read().find("\"life_diff\"") != std::string::npos);
  CHECK(std::filesystem::exists(dir / "v.md"));
  CHECK(wxvalue::run(o) == 3);
  CHECK(read().find("\"games\": 6") != std::string::npos);  // 이어서 학습
  std::filesystem::remove_all(dir, ec);
}

TEST_CASE("ai: 카드 점수표(작은 설정) — V로 행동마다 V 상승을 모아 칸을 쓰고 이어서 모은다", "ai-design 3-4b: 카드 밸류") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_cards_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  wxvalue::Options o;
  o.games = 3;
  o.holdout = 1;
  o.pool = "WXDi-D01";
  o.out = (dir / "v.json").string();
  o.report = (dir / "v.md").string();
  CHECK(wxvalue::run(o) == 3);
  wxvalue::Options c = o;
  c.value = o.out;
  c.out = (dir / "c.json").string();
  c.report = (dir / "c.md").string();
  CHECK(wxvalue::run_cards(c) == 3);
  auto read = [&] {
    std::ifstream f(c.out);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  const std::string first = read();
  CHECK(first.find("\"cells\"") != std::string::npos);
  CHECK(first.find("\"games\": 3") != std::string::npos);
  CHECK(first.find("\": [") != std::string::npos);  // 칸이 하나 이상
  CHECK(wxvalue::run_cards(c) == 3);
  CHECK(read().find("\"games\": 6") != std::string::npos);
  std::filesystem::remove_all(dir, ec);
}

TEST_CASE("ai: 갈라 보기 — 같은 시드로 다시 두면 행동 선택 번호가 같고, 같은 갈래는 같은 판 특징에서 멈춘다", "ai-design 3-4b: 갈라 보기(결정론)") {
  std::vector<wxaimatch::Branch::Point> pts, pts2;
  wxaimatch::Branch base, base2;
  base.points = &pts;
  base2.points = &pts2;
  wxaimatch::Summary sum;
  std::string why;
  CHECK(wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &base));
  CHECK(wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &base2));
  CHECK(pts.size() > 10);
  if (pts.size() <= 10) return;
  CHECK(pts.size() == pts2.size());
  CHECK(pts[5].chosen == pts2[5].chosen);
  CHECK(pts[5].x == pts2[5].x);
  // 후보가 둘 이상인 결정에서 다른 후보로 갈라 본다
  size_t k = 0;
  while (k < pts.size() && (pts[k].kinds.size() < 2 || pts[k].turn < 3)) ++k;
  CHECK(k < pts.size());
  if (k >= pts.size()) return;
  const uint32_t alt = pts[k].chosen == 0 ? 1 : 0;
  wxaimatch::Branch a, b;
  a.at = b.at = pts[k].index;
  a.pick = b.pick = alt;
  wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &a);
  wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &b);
  CHECK(a.applied);
  CHECK(a.seat == pts[k].seat);
  CHECK((a.stopped || a.ended || a.rejected));
  CHECK(a.stopped == b.stopped);
  CHECK(a.x == b.x);
}

TEST_CASE("ai: V 진단 갈래 — to_end면 판 끝까지 두며 비교 턴마다 판 특징을 남기고, horizon 턴 특징은 멈추는 갈래와 같다", "V 진단(--check-value)") {
  std::vector<wxaimatch::Branch::Point> pts;
  wxaimatch::Branch base;
  base.points = &pts;
  wxaimatch::Summary sum;
  std::string why;
  CHECK(wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &base));
  size_t k = 0;
  while (k < pts.size() && (pts[k].kinds.size() < 2 || pts[k].turn < 3)) ++k;
  CHECK(k < pts.size());
  if (k >= pts.size()) return;
  const uint32_t alt = pts[k].chosen == 0 ? 1 : 0;
  wxaimatch::Branch stop, end, end2;
  stop.at = end.at = end2.at = pts[k].index;
  stop.pick = end.pick = end2.pick = alt;
  end.to_end = end2.to_end = true;
  wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &stop);
  CHECK(wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &end));
  wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &end2);
  CHECK(end.applied && end.ended && !end.stopped);
  CHECK(end.xs.size() <= static_cast<size_t>(end.horizon));
  CHECK(end.winner == end2.winner && end.xs == end2.xs);
  if (stop.stopped) {
    CHECK(end.xs.size() == static_cast<size_t>(end.horizon));
    if (end.xs.size() == static_cast<size_t>(end.horizon)) CHECK(end.xs.back() == stop.x);
  }
}

TEST_CASE("ai: V 진단 — 합계를 파일에 남기고 이어 쌓으며, 비교 턴이 다르면 거부한다", "V 진단(--check-value)") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_vcheck_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  auto read = [&](const std::string& p) {
    std::ifstream f(p, std::ios::binary);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  wxvalue::Options o;
  o.games = 4;
  o.pool = "AI_";
  o.seed = 5;
  o.horizon = 2;
  o.out = (dir / "vc.json").string();
  o.report = (dir / "vc.md").string();
  CHECK(wxvalue::run_check_value(o) > 0);
  const std::string t1 = read(o.out);
  CHECK(t1.find("\"horizon\": 2") != std::string::npos);
  CHECK(read(o.report).find("life_diff") != std::string::npos);
  wxvalue::run_check_value(o);
  const std::string t2 = read(o.out);
  auto games = [](const std::string& t) { return std::atoi(t.c_str() + t.find(':', t.find("\"games\"")) + 1); };
  CHECK(games(t2) == games(t1) + 4);
  o.horizon = 3;
  CHECK(wxvalue::run_check_value(o) == 0);
  CHECK(read(o.out) == t2);
  std::filesystem::remove_all(dir, ec);
}

TEST_CASE("ai: 트리 V — 상태 기록을 이어 쌓고(판 수 파일), --fit-value가 학습한 파일을 V 진단이 트리로 읽는다", "ai-design 3-4c: 트리 V") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_value_tree_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  auto read = [&](const std::string& p) {
    std::ifstream f(p, std::ios::binary);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  const size_t nx = wxai_features(nullptr, nullptr, 0);
  wxvalue::Options o;
  o.games = 15;  // 판이 너무 적으면 나무가 검증 판에서 상수를 못 이긴다
  o.pool = "AI_";
  o.seed = 3;
  o.every = 1;
  o.states = (dir / "v.wxs").string();
  CHECK(wxvalue::run_states(o) == 15);
  const std::string t1 = read(o.states);
  CHECK(t1.size() > 16 && t1.compare(0, 4, "WXS1") == 0);
  uint32_t h[3] = {};
  std::memcpy(h, t1.data() + 4, 12);
  CHECK(h[0] == nx && h[1] == 0);
  const size_t head = 16 + h[2], row = 8 + 1 + 4 + 4 * nx;
  CHECK((t1.size() - head) % row == 0);
  CHECK(std::atoi(read(o.states + ".games").c_str()) == 15);
  // 값은 승패(0/1), u8은 자리
  bool both = false;
  for (size_t at = head; at + row <= t1.size(); at += row) {
    float y = 0;
    std::memcpy(&y, t1.data() + at + 9, 4);
    CHECK((y == 0.0f || y == 1.0f));
    both |= t1[at + 8] == 1;
  }
  CHECK(both);
  // 이어 쌓기: 다른 판(시드)부터
  CHECK(wxvalue::run_states(o) == 15);
  const std::string t2 = read(o.states);
  CHECK(t2.size() > t1.size() && t2.compare(0, t1.size(), t1) == 0);
  CHECK(std::atoi(read(o.states + ".games").c_str()) == 30);
  CHECK(t2.compare(t1.size(), 8, t1, head, 8) != 0);
  // 트리 V 학습
  wxgbdt::Options f;
  f.inputs = {o.states};
  f.out = (dir / "tree.json").string();
  f.report = (dir / "tree.md").string();
  f.trees = 20;
  f.min_leaf = 20;
  f.holdout = 3;
  CHECK(wxgbdt::run_fit_value(f) > 0);
  CHECK(read(f.out).find("\"wx-gbdt-1\"") != std::string::npos);
  CHECK(read(f.report).find("선형") != std::string::npos);
  // 선택지 특징이 있는 기록은 거부
  wxvalue::Options b;
  b.games = 3;
  b.pool = "AI_";
  b.seed = 9;
  b.out = (dir / "cells.json").string();
  b.report = (dir / "b.md").string();
  b.samples = (dir / "s.wxs").string();
  wxvalue::run_branch(b);
  wxgbdt::Options bad = f;
  bad.inputs = {b.samples};
  bad.out = (dir / "bad.json").string();
  CHECK(wxgbdt::run_fit_value(bad) == 0);
  // V 진단이 트리 V를 읽는다. --learn-value는 트리 파일을 거부한다
  wxvalue::Options c;
  c.games = 3;
  c.pool = "AI_";
  c.seed = 5;
  c.horizon = 1;
  c.value = f.out;
  c.out = (dir / "vc.json").string();
  c.report = (dir / "vc.md").string();
  CHECK(wxvalue::run_check_value(c) > 0);
  CHECK(read(c.report).find("트리") != std::string::npos);
  wxvalue::Options l;
  l.games = 1;
  l.holdout = 1;
  l.pool = "AI_";
  l.out = f.out;
  l.report = (dir / "l.md").string();
  CHECK(wxvalue::run(l) == 0);
  // V 진단 옛 형식(version 없음)은 거부
  std::ofstream(c.out, std::ios::binary) << "{\"horizon\": 1, \"games\": 3, \"rows\": [[1]]}";
  CHECK(wxvalue::run_check_value(c) == 0);
  std::filesystem::remove_all(dir, ec);
}

TEST_CASE("ai: --action-model-ab — AI 자리만 그 행동 이득 모델을 쓰고, 같은 파일이면 판이 그대로다. 못 읽으면 전부 실패", "ai-design 3-6: 표·모델 A/B") {
  wxaimatch::Options o;
  o.games = 4;
  o.seed = 4242;
  o.ai_vs_ai = true;
  o.pool = "AI_";
  const auto base = wxaimatch::run(o);
  o.action_model_ab = wxtest::data_dir() + "/ai/data/action_model.json";
  const auto same = wxaimatch::run(o);
  CHECK(base.failed == 0 && same.failed == 0);
  CHECK(same.turns == base.turns && same.requests == base.requests);
  o.action_model_ab = wxtest::data_dir() + "/ai/data/없는_모델.json";
  const auto bad = wxaimatch::run(o);
  CHECK(bad.failed == 4);
}

TEST_CASE("ai: 학습 칸의 카드 — 【起】는 능력 문장이 적힌 카드(키가 루리그에 준 【起】은 키), 그 밖은 행동의 카드", "사용자 2026-12-10: 키가 준 【起】이 루리그 레벨마다 흩어지고 원래 【起】과 섞였다") {
  wxai_impl::Option o;
  o.kind = WX_ACT_ABILITY;
  o.desc = 1234 * 32 + 3;  // 키(cid 1234)의 능력 줄 3
  CHECK(wxai_impl::table_cid(o, 777) == 1234);  // 행동의 카드는 루리그(777)
  o.desc = 777 * 32;        // 루리그 자신의 【起】: 지금과 같은 칸
  CHECK(wxai_impl::table_cid(o, 777) == 777);
  o.desc = 0;               // 설명 번호가 없으면 행동의 카드
  CHECK(wxai_impl::table_cid(o, 777) == 777);
  o.kind = WX_ACT_USE;      // 아츠 등은 행동의 카드 그대로
  o.desc = 1234 * 32;
  CHECK(wxai_impl::table_cid(o, 555) == 555);
}

TEST_CASE("ai: 연계 칸 — 갈라 보기가 같은 턴 직전 행동 → 다음 행동의 나머지 이득을 \"x…\" 칸으로 쓰고, 다시 읽어도 그대로다", "ai-design 3-4b: 연계 보너스(A5f)") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_combo_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  std::filesystem::copy_file(wxtest::data_dir() + "/ai/data/card_values.json", dir / "t.json", ec);  // 카드 점수가 있는 표에서 시작
  wxvalue::Options o;
  o.games = 8;
  o.pool = "AI_";
  o.seed = 5;
  o.out = (dir / "t.json").string();
  o.report = (dir / "t.md").string();
  wxvalue::run_branch(o);
  auto read = [&](const std::string& p) {
    std::ifstream f(p);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  auto count_x = [](const std::string& s) {
    size_t n = 0;
    for (size_t p = s.find("\"x"); p != std::string::npos; p = s.find("\"x", p + 1)) ++n;
    return n;
  };
  const std::string first = read(o.out);
  const size_t nx = count_x(first);
  CHECK(nx > 0);
  CHECK(read(o.report).find("좋은 연계") != std::string::npos);
  // 0판으로 다시 돌리면 읽고 그대로 쓴다(연계 칸이 카드 칸으로 섞이지 않는다)
  o.games = 0;
  wxvalue::run_branch(o);
  const std::string again = read(o.out);
  CHECK(count_x(again) == nx);
  CHECK(again.find("\"0.") == std::string::npos);
  // AI가 연계 칸이 든 표를 읽는다
  wxai_options ao{};
  ao.card_values_json = again.c_str();
  wxai* ai = wxai_create(&ao);
  CHECK(ai != nullptr);
  if (ai) wxai_destroy(ai);
  std::filesystem::remove_all(dir, ec);
}

TEST_CASE("ai: 카드 고르기 칸 — card_pick이 켜지면 카드 점수표의 고르기 칸이 기본 판단을 뒤집는다(에나 차지)", "ai-design 3-4b: 카드 고르기 학습(A5i)") {
  // 고르기 칸 종류 = 32 + 힌트(내 카드). 에나 차지(힌트 4)에서 레벨 1을 보내는 게 낫다고 배운 표(상황 6개 모두)
  std::string cv = "{\"shrink\": 30, \"cells\": {";
  for (int sit = 0; sit < 6; ++sit)
    cv += (sit ? ", " : "") + std::string("\"414.36.") + std::to_string(sit) + "\": [100, 50], \"1860.36." + std::to_string(sit) + "\": [100, -50]";
  cv += "}}";
  for (int on = 0; on < 2; ++on) {
    AiBoard b(std::vector<uint32_t>(40, 414), on ? "{\"weights\": {\"card_pick\": 100}}" : nullptr, nullptr, cv.c_str());
    b.put(1402, 0, "lrig_center");  // 레벨 1 タマ
    b.put(255, 1, "lrig_center");
    const uint32_t lv1 = b.put(414, 0, "hand");
    const uint32_t lv4 = b.put(1860, 0, "hand");
    b.begin(0, WX_PHASE_ENA);
    uint32_t picks[8];
    size_t n = 0;
    CHECK(wxai_respond(b.ai, picks, 8, &n) == WXAI_ANSWER && n == 1);
    CHECK(picks[0] == (on ? lv1 : lv4));  // 끄면 기본 판단(당장 못 내는 레벨 4), 켜면 표대로 레벨 1
    CHECK(wxai_option_pick(b.ai, 0, nullptr) == 32 + WX_HINT_ENA_CHARGE);
  }
}

TEST_CASE("ai: 카드 고르기 갈라 보기 — 고르기 지점을 기록하고, 고른 카드를 다른 카드로 바꾼 답으로 갈라 둔다", "ai-design 3-4b: 카드 고르기 학습(A5i)") {
  std::vector<wxaimatch::Branch::Point> pts;
  wxaimatch::Branch base;
  base.points = &pts;
  base.picks = true;
  wxaimatch::Summary sum;
  std::string why;
  CHECK(wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &base));
  size_t k = 0;
  while (k < pts.size() && !(pts[k].type == WX_REQ_SELECT_CARDS && !pts[k].answer.empty() && pts[k].answer.size() < pts[k].handles.size())) ++k;
  CHECK(k < pts.size());
  if (k >= pts.size()) return;
  const auto& pt = pts[k];
  CHECK(pt.kinds.size() == pt.handles.size());
  size_t other = 0;
  while (other < pt.handles.size() && std::find(pt.answer.begin(), pt.answer.end(), pt.handles[other]) != pt.answer.end()) ++other;
  CHECK(other < pt.handles.size());
  wxaimatch::Branch a;
  a.picks = true;
  a.at = pt.index;
  a.pick_answer = pt.answer;
  a.pick_answer[0] = pt.handles[other];
  wxaimatch::play(42, "AI_Tama", "AI_Aiyai", true, 0, why, sum, nullptr, wxaimatch::Exec::On, nullptr, nullptr, &a);
  CHECK(a.applied);
  CHECK(a.seat == pt.seat);
  CHECK((a.stopped || a.ended || a.rejected));
}

TEST_CASE("ai: 같은 카드의 선택 발동에는 한 턴에 8번까지만 「예」(스스로 다시 발동하는 고리를 끊는다)", "A/B 중 무한 루프: 에나의 카드를 코스트로 → 그 카드를 장에 → 에나로 → 다시 발동(시드 30698)") {
  AiBoard b(std::vector<uint32_t>(40, 414));
  b.put(1402, 0, "lrig_center");
  b.put(255, 1, "lrig_center");
  const uint32_t src = b.put(414, 0, "ena");
  b.begin(0);
  // USE_TRIGGER 예/아니오 요청 메시지(코어와 같은 모양): 선택지 0(아니오)·1(예), 출처 src·능력 문장 7
  std::vector<uint8_t> m;
  auto put = [&](uint32_t v, int bytes) {
    for (int i = 0; i < bytes; ++i) m.push_back(static_cast<uint8_t>(v >> (8 * i)));
  };
  put(0, 4);
  put(WX_MSG_REQUEST, 2);
  put(WX_REQ_YES_NO, 1);
  put(0, 1);
  put(WX_HINT_USE_TRIGGER, 4);
  put(1, 4);
  put(1, 4);
  put(2, 2);
  for (uint32_t v = 0; v < 2; ++v) {
    put(v, 4);
    put(0, 4);
    put(0, 4);
  }
  put(0, 1);
  put(src, 4);
  put(7, 4);
  const uint32_t size = static_cast<uint32_t>(m.size() - 4);
  for (int i = 0; i < 4; ++i) m[i] = static_cast<uint8_t>(size >> (8 * i));
  for (int k = 0; k < 10; ++k) {
    wxai_on_message(b.ai, m.data(), m.size());
    uint32_t picks[4];
    size_t n = 0;
    CHECK(wxai_respond(b.ai, picks, 4, &n) == WXAI_ANSWER && n == 1);
    CHECK(picks[0] == (k < 8 ? 1u : 0u));
  }
}

TEST_CASE("ai: 끝내기 기준 표(\"baseline\": \"end\")는 같은 종류 평균을 빼지 않고 칸 값을 그대로 쓴다", "A5j: 갈라 보기 --vs-end") {
  // 에나 차지(고르기 칸 36)에 레벨 1 칸 하나뿐: 평균 기준이면 평균 = 자기라 0, 끝내기 기준이면 +50/130
  for (int end = 0; end < 2; ++end) {
    std::string cv = std::string("{\"shrink\": 30, ") + (end ? "\"baseline\": \"end\", " : "") + "\"cells\": {";
    for (int sit = 0; sit < 6; ++sit) cv += (sit ? ", " : "") + std::string("\"414.36.") + std::to_string(sit) + "\": [100, 50]";
    cv += "}}";
    AiBoard b(std::vector<uint32_t>(40, 414), "{\"weights\": {\"card_pick\": 100}}", nullptr, cv.c_str());
    b.put(1402, 0, "lrig_center");
    b.put(255, 1, "lrig_center");
    const uint32_t lv1 = b.put(414, 0, "hand");
    const uint32_t lv4 = b.put(1860, 0, "hand");
    b.begin(0, WX_PHASE_ENA);
    uint32_t picks[8];
    size_t n = 0;
    CHECK(wxai_respond(b.ai, picks, 8, &n) == WXAI_ANSWER && n == 1);
    CHECK(picks[0] == (end ? lv1 : lv4));
  }
}

TEST_CASE("ai: 고르기 모델 — pick_model이 켜지면 카드 특징 × 배운 가중치(공통 + 종류)가 기본 판단을 뒤집는다(에나 차지)", "ai-design 3-4b: 고르기 모델(A5k)") {
  // 특징 7 = lv_now(지금 루리그 레벨로 낼 수 있는 시그니). 공통 +1이면 레벨 1을 보내고, 에나 차지 종류(36)가 −2를 더하면 기본대로 레벨 4
  const std::string zeros = "0, 0, 0, 0, 0, 0, 0, ";
  const std::string g = "[" + zeros + "1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]";
  const std::string k = "[" + zeros + "-2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]";
  const std::string plain = "{\"shrink\": 30,\n  \"pick_model\": {\"n\": 10, \"global\": " + g + ", \"kinds\": {}},\n  \"cells\": {}}";
  const std::string kinded = "{\"shrink\": 30,\n  \"pick_model\": {\"n\": 10, \"global\": " + g + ", \"kinds\": {\"36\": " + k + "}},\n  \"cells\": {}}";
  struct Run {
    const char* weights;
    const std::string* table;
    bool lv1;
  } runs[] = {{nullptr, &plain, false}, {"{\"weights\": {\"pick_model\": 100}}", &plain, true}, {"{\"weights\": {\"pick_model\": 100}}", &kinded, false}};
  for (const Run& r : runs) {
    AiBoard b(std::vector<uint32_t>(40, 414), r.weights, nullptr, r.table->c_str());
    b.put(1402, 0, "lrig_center");  // 레벨 1 タマ
    b.put(255, 1, "lrig_center");
    const uint32_t lv1 = b.put(414, 0, "hand");
    const uint32_t lv4 = b.put(1860, 0, "hand");
    b.begin(0, WX_PHASE_ENA);
    uint32_t picks[8];
    size_t n = 0;
    CHECK(wxai_respond(b.ai, picks, 8, &n) == WXAI_ANSWER && n == 1);
    CHECK(picks[0] == (r.lv1 ? lv1 : lv4));
    // 특징: 선택지마다 레벨 1이면 lv_now, 레벨 4(루리그 레벨 1)면 lv_far
    float x[64];
    CHECK(wxai_pick_features(b.ai, 0, x, 64) == 28);
    CHECK(std::string(wxai_pick_feature_name(7)) == "lv_now");
    for (size_t i = 0; i < 2; ++i) {
      uint32_t h = 0;
      wxai_option_pick(b.ai, i, &h);
      wxai_pick_features(b.ai, i, x, 64);
      CHECK(x[7] == (h == lv1 ? 1.0f : 0.0f));
      CHECK(x[9] == (h == lv4 ? 1.0f : 0.0f));
      CHECK(x[19] == 1.0f);  // 패에 있다
    }
  }
}

TEST_CASE("ai: 고르기 모델 — 갈라 보기가 회귀 합계를 모으고, --fit-picks가 풀어 표의 \"pick_model\"에 쓴다", "ai-design 3-4b: 고르기 모델(A5k)") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_pick_model_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  auto read = [&](const std::filesystem::path& p) {
    std::ifstream f(p, std::ios::binary);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  wxvalue::Options o;
  o.games = 12;
  o.pool = "AI_";
  o.seed = 5;
  o.picks = true;
  o.out = (dir / "cells.json").string();
  o.report = (dir / "r.md").string();
  o.pick_stats = (dir / "ps.json").string();
  wxvalue::run_branch(o);
  const std::string ps = read(o.pick_stats);
  CHECK(ps.find("\"features\": 28") != std::string::npos);
  CHECK(ps.find("\"k3") != std::string::npos || ps.find("\"k1") != std::string::npos);  // 내 카드(32~) 또는 상대 카드(96~) 종류
  // 이어서 모으면 횟수가 늘기만 한다(0판이면 그대로)
  o.games = 0;
  wxvalue::run_branch(o);
  CHECK(read(o.pick_stats) == ps);
  // 합성 합계: 종류 36, 후보 1000개, 특징마다 분산 1, lv_now(7)만 y와 상관(기울기 0.5) → 공통 가중치 ≈ 0.5·1000/1020
  std::string syn = "{\"features\": 28, \"kinds\": {\n\"k36\": {\"n\": 1000, \"yy\": 300, \"xy\": [";
  for (int i = 0; i < 28; ++i) syn += (i ? ", " : "") + std::string(i == 7 ? "500" : "0");
  syn += "], \"xx\": [";
  for (int i = 0; i < 28 * 28; ++i) syn += (i ? ", " : "") + std::string(i % 29 == 0 ? "1000" : "0");
  syn += "]}}}\n";
  std::ofstream(dir / "syn.json", std::ios::binary) << syn;
  std::ofstream(dir / "t.json", std::ios::binary) << "{\n  \"shrink\": 30,\n  \"cells\": {\n    \"414.36.1\": [10, 1]\n  }\n}\n";
  CHECK(wxvalue::run_fit_picks((dir / "t.json").string(), {(dir / "syn.json").string()}, (dir / "fit.md").string()));
  const std::string t = read(dir / "t.json");
  const size_t pm = t.find("\"pick_model\"");
  CHECK(pm != std::string::npos && pm < t.find("\"cells\""));
  CHECK(t.find("\"414.36.1\": [10, 1]") != std::string::npos);  // 칸은 그대로
  CHECK(t.find("0.49") != std::string::npos);
  CHECK(read(dir / "fit.md").find("lv_now") != std::string::npos);
  // 다시 풀면 줄을 바꾼다(두 줄이 되지 않는다)
  CHECK(wxvalue::run_fit_picks((dir / "t.json").string(), {(dir / "syn.json").string()}, (dir / "fit.md").string()));
  const std::string t2 = read(dir / "t.json");
  CHECK(t2.find("\"pick_model\"", t2.find("\"pick_model\"") + 1) == std::string::npos);
  CHECK(t2 == t);
  std::filesystem::remove_all(dir, ec);
}

TEST_CASE("ai: 행동 이득 기록 — 갈라 보기가 후보마다 (판 특징, 선택지 특징, 이득) 한 줄을 이어 붙이고, 머리가 다르면 거부한다", "ai-design 3-6: 행동 이득 예측 모델(학습 데이터)") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_samples_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  auto read = [&](const std::string& p) {
    std::ifstream f(p, std::ios::binary);
    return std::string((std::istreambuf_iterator<char>(f)), {});
  };
  const size_t nx = wxai_features(nullptr, nullptr, 0), no = wxai_option_features(nullptr, 0, nullptr, 0);
  CHECK(no == 34);
  CHECK(std::string(wxai_option_feature_name(0)) == "is_pick");
  CHECK(std::string(wxai_option_feature_name(6)) == "card_value");
  const size_t row = 8 + 1 + 4 + 4 * (nx + no);
  auto head_size = [&](const std::string& t) -> size_t {
    if (t.size() < 16 || t.compare(0, 4, "WXS1") != 0) return 0;
    uint32_t v[3];
    std::memcpy(v, t.data() + 4, 12);
    return v[0] == nx && v[1] == no ? 16 + v[2] : 0;
  };
  wxvalue::Options o;
  o.games = 6;
  o.pool = "AI_";
  o.seed = 9;
  o.out = (dir / "cells.json").string();
  o.report = (dir / "r.md").string();
  o.samples = (dir / "s.wxs").string();
  CHECK(wxvalue::run_branch(o) > 0);
  const std::string t1 = read(o.samples);
  const size_t h = head_size(t1);
  CHECK(h > 0);
  CHECK(t1.size() > h);
  CHECK((t1.size() - h) % row == 0);
  // 카드 고르기 갈라 보기도 같은 파일에 이어 붙는다(머리는 한 번)
  o.picks = true;
  wxvalue::run_branch(o);
  const std::string t2 = read(o.samples);
  CHECK(t2.size() > t1.size());
  CHECK(t2.compare(0, t1.size(), t1) == 0);
  CHECK((t2.size() - h) % row == 0);
  bool any_pick = false;
  for (size_t at = t1.size(); at + row <= t2.size(); at += row) {
    float is_pick = 0;
    std::memcpy(&is_pick, t2.data() + at + 13 + 4 * nx, 4);
    any_pick = any_pick || is_pick == 1.0f;
  }
  CHECK(any_pick);
  // 중간에 멈춰 잘린 줄이 남았으면 잘라 내고 이어 쓴다(줄 경계가 밀리지 않는다)
  { std::ofstream(o.samples, std::ios::binary | std::ios::app) << "z"; }
  o.picks = false;
  CHECK(wxvalue::run_branch(o) > 0);
  const std::string t3 = read(o.samples);
  CHECK((t3.size() - h) % row == 0);
  CHECK(t3.compare(0, t2.size(), t2) == 0);
  CHECK(static_cast<uint8_t>(t3[t2.size() + 8]) <= 1);
  // --both: 한 번 실행에 행동 선택·카드 고르기 기록이 함께 쌓인다
  o.both = true;
  o.games = 16;
  o.samples = (dir / "both.wxs").string();
  CHECK(wxvalue::run_branch(o) > 0);
  {
    const std::string t4 = read(o.samples);
    const size_t h4 = head_size(t4);
    int kinds[2] = {};
    for (size_t at = h4; h4 && at + row <= t4.size(); at += row) {
      float is_pick = 0;
      std::memcpy(&is_pick, t4.data() + at + 13 + 4 * nx, 4);
      ++kinds[is_pick == 1.0f ? 1 : 0];
    }
    CHECK(kinds[0] > 0 && kinds[1] > 0);
  }
  o.both = false;
  // 머리가 다른 파일에는 붙이지 않는다
  { std::ofstream(dir / "bad.wxs", std::ios::binary) << "WXS1xxxxxxxxxxxx"; }
  o.samples = (dir / "bad.wxs").string();
  CHECK(wxvalue::run_branch(o) == 0);
}

// 행동 이득 모델 파일(ai_model.h 형식)의 특징 이름: 판 특징 → 선택지 특징
static std::string model_names_json() {
  std::string s;
  const size_t nx = wxai_features(nullptr, nullptr, 0), no = wxai_option_features(nullptr, 0, nullptr, 0);
  for (size_t i = 0; i < nx + no; ++i)
    s += std::string(i ? ", " : "") + "\"" + (i < nx ? wxai_feature_name(i) : wxai_option_feature_name(i - nx)) + "\"";
  return s;
}

TEST_CASE("ai: 행동 이득 모델 — action_model이 켜지면 모델 예측 × 가중치가 행동 점수에 더해지고, 특징 이름이 다른 모델은 쓰지 않는다", "ai-design 3-6: 행동 이득 예측 모델") {
  const size_t nx = wxai_features(nullptr, nullptr, 0);
  // 나무 하나: 선택지 특징 kind(1번) <= 0.5(끝내기)면 +1, 아니면 0
  const std::string tree = "[[" + std::to_string(nx + 1) + ",0.5,1,2,0, -1,0,0,0,1, -1,0,0,0,0]]";
  const std::string model = "{\"format\": \"wx-gbdt-1\", \"nx\": " + std::to_string(nx) + ", \"names\": [" + model_names_json() +
                            "], \"base\": 0, \"trees\": " + tree + "}";
  std::string wrong = model;
  wrong.replace(wrong.find("\"is_pick\""), 9, "\"is_pickX\"");
  const char* on = R"({"weights": {"action_model": 1000}})";
  struct Run {
    const char* weights;
    const std::string* model;
    uint8_t want;
  } runs[] = {{nullptr, &model, WX_ACT_PLAY_SIGNI}, {on, &model, WX_ACT_END}, {on, &wrong, WX_ACT_PLAY_SIGNI}};
  for (const auto& run : runs) {
    AiBoard b(std::vector<uint32_t>(40, 414), run.weights, nullptr, nullptr, nullptr, run.model->c_str());
    b.put(255, 0, "lrig_center");
    b.put(255, 1, "lrig_center");
    b.put(414, 0, "hand");
    b.begin(0);
    const auto [kind, h] = b.ai_action();
    CHECK(kind == run.want);
    if (run.want == WX_ACT_END) {  // 판단 보기의 모델 칸
      std::vector<wxai_explain_row> rows(wxai_explain(b.ai, nullptr, 0));
      wxai_explain(b.ai, rows.data(), rows.size());
      for (const auto& e : rows) CHECK(e.model == (b.act_kinds[e.option] == WX_ACT_END ? 1000.0 : 0.0));
    }
  }
}

TEST_CASE("ai: 행동 이득 모델 학습 — 판 특징 × 선택지 특징이 얽힌 이득을 --fit-model이 배우고, 쓴 파일을 AI가 그대로 읽는다", "ai-design 3-6: 행동 이득 예측 모델(GBDT)") {
  const auto dir = std::filesystem::temp_directory_path() / "wx_fit_model_case";
  std::error_code ec;
  std::filesystem::remove_all(dir, ec);
  std::filesystem::create_directories(dir);
  const size_t nx = wxai_features(nullptr, nullptr, 0), no = wxai_option_features(nullptr, 0, nullptr, 0), F = nx + no;
  const size_t col_level = nx + 6 + 10;  // 선택지 특징: 머리 6 + 카드 특징 level(10)
  // 지점 3000개 × 후보 3개. 이득 = (판 특징 0번이 1이면 +, 0이면 −) × 레벨(지점 안에서 가운데로)
  std::string names;
  for (size_t i = 0; i < F; ++i) names += std::string(i < nx ? wxai_feature_name(i) : wxai_option_feature_name(i - nx)) + "\n";
  std::string t = "WXS1";
  auto u32 = [&](uint32_t v) { t.append(reinterpret_cast<const char*>(&v), 4); };
  u32(static_cast<uint32_t>(nx));
  u32(static_cast<uint32_t>(no));
  u32(static_cast<uint32_t>(names.size()));
  t += names;
  uint64_t r = 12345;
  auto next = [&] { return r = r * 6364136223846793005ull + 1442695040888963407ull, static_cast<uint32_t>(r >> 33); };
  for (uint64_t p = 0; p < 3000; ++p) {
    const float u = static_cast<float>(next() % 2);
    float lv[3], mean = 0;
    for (float& v : lv) mean += (v = static_cast<float>(next() % 6) / 5) / 3;
    for (int k = 0; k < 3; ++k) {
      std::vector<float> x(F, 0.0f);
      x[0] = u;
      x[col_level] = lv[k];
      const float y = (u > 0.5f ? 0.1f : -0.1f) * (lv[k] - mean);
      const uint8_t chosen = k == 0;
      t.append(reinterpret_cast<const char*>(&p), 8);
      t.append(reinterpret_cast<const char*>(&chosen), 1);
      t.append(reinterpret_cast<const char*>(&y), 4);
      t.append(reinterpret_cast<const char*>(x.data()), 4 * F);
    }
  }
  const std::string in = (dir / "s.wxs").string();
  { std::ofstream(in, std::ios::binary) << t; }
  wxgbdt::Options o;
  o.inputs = {in};
  o.out = (dir / "m.json").string();
  o.report = (dir / "m.md").string();
  o.min_leaf = 20;
  o.trees = 200;
  o.lr = 0.2;
  CHECK(wxgbdt::run_fit(o) > 0);
  std::ifstream mf(o.out, std::ios::binary);
  const std::string m((std::istreambuf_iterator<char>(mf)), {});
  auto num = [&](const char* key) { return std::strtod(m.c_str() + m.find(':', m.find(key)) + 1, nullptr); };
  // 얽힘을 배웠다. 이득이 지점 평균(다른 후보)에도 달려 줄 하나로는 다 못 맞히므로 절반 넘게 줄었는지만
  CHECK(num("\"val_mse\"") < 0.5 * num("\"val_mse0\""));
  wxai_impl::TreeModel tm;
  CHECK(tm.load(m));
  CHECK(tm.dim() == F);
  std::vector<float> x(F, 0.0f);
  x[0] = 1;
  x[col_level] = 1;
  const double hi = tm.predict(x.data());
  x[col_level] = 0;
  const double lo = tm.predict(x.data());
  CHECK(hi > lo + 0.05);
  x[0] = 0;
  CHECK(tm.predict(x.data()) > hi - 0.02);  // 판 특징이 0이면 레벨이 낮은 쪽이 좋다
  std::ifstream rf(o.report, std::ios::binary);
  const std::string rep((std::istreambuf_iterator<char>(rf)), {});
  CHECK(rep.find("| 행동 고르기 | 300 |") != std::string::npos);
  CHECK(rep.find(wxai_feature_name(0)) != std::string::npos);
  // 머리가 다른 파일끼리는 합치지 않는다
  { std::ofstream(dir / "bad.wxs", std::ios::binary) << "WXS1" << std::string(12, '\0'); }
  o.inputs = {in, (dir / "bad.wxs").string()};
  CHECK(wxgbdt::run_fit(o) == 0);
}

TEST_CASE("ai: 행동 태그 — 효과 처리 기록을 켜도 판은 그대로고, 고른 카드에 부른 함수가 그 고르기 키에 모인다", "ai-phase-b 3-2: 선택을 행동으로 이름 붙이기(엿듣기, 시안 2026-12-08)") {
  std::vector<uint8_t> plain, traced;
  wxaimatch::Summary sum;
  std::string why;
  wxaimatch::TagLog log;
  for (uint64_t seed = 42; seed < 45; ++seed) {
    plain.clear();
    traced.clear();
    CHECK(wxaimatch::play(seed, "AI_Tama", "AI_Aiyai", true, 0, why, sum, &plain));
    CHECK(wxaimatch::play(seed, "AI_Tama", "AI_Aiyai", true, 0, why, sum, &traced, wxaimatch::Exec::On, nullptr, nullptr, nullptr, &log));
    CHECK(plain == traced);  // 기록은 대전에 손대지 않는다
  }
  CHECK(!log.picks.empty());
  bool banish = false;
  for (const auto& [k, fs] : log.picks) {
    CHECK(std::strtoul(k.c_str(), nullptr, 10) != 0);  // 효과 밖의 고르기는 잇지 않는다
    if (k.find(".21.") != std::string::npos && fs.count("Banish")) banish = true;
  }
  CHECK(banish);  // 대상(힌트 21)을 골라 배니시하는 효과가 있다
}

TEST_CASE("ai: 행동 태그 — 표가 있으면 고르기 칸 종류가 128/192 + 태그, 같은 효과의 두 번째 고르기는 n = 1 키를 본다", "ai-phase-b 3-2: 선택을 행동으로 이름 붙이기") {
  const uint32_t desc = 1402 * 32 + 16;  // 아무 효과 설명 번호
  const std::string tags = "{\"picks\": {\"" + std::to_string(desc) + ".21.0\": {\"Banish\": 3, \"RevealCards\": 3}, \"" +
                           std::to_string(desc) + ".21.1\": {\"SendToHand\": 2}}}";
  auto req = [&](uint32_t handle) {
    std::vector<uint8_t> b;
    put(b, 0, 4);
    put(b, WX_MSG_REQUEST, 2);
    put(b, WX_REQ_SELECT_CARDS, 1);
    put(b, 0, 1);
    put(b, WX_HINT_TARGET, 4);
    put(b, 1, 4);
    put(b, 1, 4);
    put(b, 1, 2);
    put(b, handle, 4);
    put(b, 0, 1);
    put(b, 0, 4);
    put(b, desc, 4);
    const uint32_t size = static_cast<uint32_t>(b.size() - 4);
    for (int i = 0; i < 4; ++i) b[i] = static_cast<uint8_t>(size >> (8 * i));
    return b;
  };
  for (int on = 0; on < 2; ++on) {
    AiBoard b(std::vector<uint32_t>(40, 414), nullptr, nullptr, nullptr, on ? tags.c_str() : nullptr);
    b.put(1402, 0, "lrig_center");
    b.put(255, 1, "lrig_center");
    const uint32_t opp = b.put(414, 1, "signi_center");
    b.begin(0);
    auto m = req(opp);
    wxai_on_message(b.ai, m.data(), m.size());
    CHECK(wxai_option_pick(b.ai, 0, nullptr) == (on ? 192 + 1 : 96 + WX_HINT_TARGET));  // 배니시(공개보다 옮기기가 앞)
    wxai_on_message(b.ai, m.data(), m.size());  // 같은 효과가 연달아 낸 두 번째 대상 고르기
    CHECK(wxai_option_pick(b.ai, 0, nullptr) == (on ? 192 + 3 : 96 + WX_HINT_TARGET));  // 패로
  }
  CHECK(std::string(wxai_tag_name(1)) == "배니시");
  CHECK(wxai_tag_of("UpdatePower-") == 12);
}

TEST_CASE("ai: 효과로 장에 낼 존 — 내 턴은 패에서 낼 때와 같은 존 점수(정면이 빈 칸), 상대 턴은 어택할 상대 시그니 정면(막기). 첫 빈 칸이 아니다", "사용자 관전 2026-12-08: 적절하지 않은 존에 배치, 상대 턴 고기방패를 엉뚱한 데 세웠다") {
  for (uint8_t tp = 0; tp < 2; ++tp) {
    AiBoard b(std::vector<uint32_t>(40, 414));
    b.put(1402, 0, "lrig_center");
    b.put(255, 1, "lrig_center");
    for (int i = 0; i < 7; ++i) b.put(414, 0, "life_cloth");  // 라이프가 넉넉하면 내 턴에는 막는 칸보다 빈 정면
    b.put(411, 1, "signi_center");  // 레벨 3(상대 루리그 레벨 3에 룰로 트래시되지 않게), 업 상태
    b.begin(tp);
    const uint16_t center = b.zone(0, "signi_center");
    std::vector<uint8_t> m;
    put(m, 0, 4);
    put(m, WX_MSG_REQUEST, 2);
    put(m, WX_REQ_SELECT_OPTION, 1);
    put(m, 0, 1);
    put(m, WX_HINT_ZONE, 4);
    put(m, 1, 4);
    put(m, 1, 4);
    put(m, 3, 2);
    // 첫 후보가 답이 아니게: 내 턴은 가운데를 처음에, 상대 턴은 마지막에
    const char* order[2][3] = {{"signi_center", "signi_left", "signi_right"}, {"signi_left", "signi_right", "signi_center"}};
    for (const char* z : order[tp]) {
      put(m, b.zone(0, z), 4);
      put(m, 0, 4);
      put(m, 0, 4);
    }
    put(m, 0, 1);
    put(m, 0, 4);
    put(m, 0, 4);
    const uint32_t size = static_cast<uint32_t>(m.size() - 4);
    for (int i = 0; i < 4; ++i) m[i] = static_cast<uint8_t>(size >> (8 * i));
    wxai_on_message(b.ai, m.data(), m.size());
    uint32_t picks[4];
    size_t n = 0;
    CHECK(wxai_respond(b.ai, picks, 4, &n) == WXAI_ANSWER && n == 1);
    if (tp == 0) CHECK(picks[0] != center);  // 내 턴: 정면이 빈 칸(다음 턴 어택)
    else CHECK(picks[0] == center);          // 상대 턴: 어택해 올 상대 시그니 정면을 막는다
  }
}

namespace {

// 실패하면 그 케이스를 멈춘다(식은 한 번만 계산)
#define NN_REQUIRE(expr)                                                  \
  do {                                                                    \
    if (!(expr)) {                                                        \
      ++wxtest::failures();                                               \
      std::printf("    CHECK 실패 %s:%d: %s\n", __FILE__, __LINE__, #expr); \
      return;                                                             \
    }                                                                     \
  } while (0)

// nn/make_parity.py와 같은 식의 토큰
std::vector<wxai_token> parity_tokens() {
  const uint8_t types[] = {0, 1, 2, 2, 2, 2, 2, 5, 3, 3, 3, 3, 4};
  std::vector<wxai_token> out;
  for (int t = 0; t < 13; ++t) {
    wxai_token k{};
    k.type = types[t];
    k.cid = static_cast<uint32_t>(100 + 7 * t);
    k.desc = static_cast<uint32_t>(3 * t);
    k.aux = static_cast<uint32_t>(t % 4);
    for (int j = 0; j < WXAI_TOKEN_F; ++j)
      if ((t + j) % 3) k.f[j] = static_cast<float>(std::sin(0.37 * t + 0.11 * j));
    out.push_back(k);
  }
  return out;
}

std::string read_bin(const std::string& path) {
  std::ifstream f(path, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

}  // namespace

TEST_CASE("ai: 신경망 순전파가 PyTorch와 같음", "ai-design 3-7 확인: C++ 순전파와 PyTorch 출력이 1e-4 안에서 같다(nn/make_parity.py)") {
  const std::string blob = read_bin(std::string(WX_CASES_DIR) + "/nn/parity.wxn");
  std::ifstream exp(std::string(WX_CASES_DIR) + "/nn/parity.txt");
  int T = 0;
  float value = 0;
  exp >> T >> value;
  std::vector<float> want;
  for (float x; exp >> x;) want.push_back(x);
  wxai_impl::Net net;
  std::string err;
  NN_REQUIRE(net.load(reinterpret_cast<const uint8_t*>(blob.data()), blob.size(), err));
  const auto toks = parity_tokens();
  NN_REQUIRE(static_cast<int>(toks.size()) == T);
  std::vector<float> got;
  float v = 0;
  net.forward(toks, got, v);
  CHECK(std::fabs(v - value) < 1e-4f);
  NN_REQUIRE(got.size() == want.size());
  for (size_t i = 0; i < got.size(); ++i) CHECK(std::fabs(got[i] - want[i]) < 1e-4f);
  // 잘린 파일은 거부
  CHECK(!net.load(reinterpret_cast<const uint8_t*>(blob.data()), blob.size() - 10, err));
}

TEST_CASE("ai: 신경망 정책은 요청 모양에 맞게 답하고 토큰은 후보 + 그만으로 끝난다", "ai-design 1: 모든 요청에 합법 응답, 3-7 입력 순서") {
  const std::string blob = read_bin(std::string(WX_CASES_DIR) + "/nn/parity.wxn");
  auto make = [&](uint64_t seed, float temp) {
    wxai_options o{};
    o.seed = seed;
    o.card_reader = wxfuzz::read_real_card;
    o.policy = reinterpret_cast<const uint8_t*>(blob.data());
    o.n_policy = blob.size();
    o.policy_temp = temp;
    return wxai_create(&o);
  };
  wxai* ai = make(5, 0);
  CHECK(std::string(wxai_error(ai)).empty());
  uint32_t picks[8], idx[8];
  size_t n = 0;
  const auto sel = request(WX_REQ_SELECT_CARDS, 0, 2, 3, {21, 22, 23, 24}, false);
  wxai_on_message(ai, sel.data(), sel.size());
  std::vector<wxai_token> toks(wxai_tokens(ai, nullptr, 0, nullptr, 0));
  wxai_tokens(ai, nullptr, 0, toks.data(), toks.size());
  NN_REQUIRE(toks.size() >= 7);
  CHECK(toks[0].type == WXAI_TOKEN_GAME);
  CHECK(toks[1].type == WXAI_TOKEN_REQUEST);
  CHECK(toks.back().type == WXAI_TOKEN_STOP);
  for (size_t i = toks.size() - 5; i + 1 < toks.size(); ++i) CHECK(toks[i].type == WXAI_TOKEN_OPTION);
  NN_REQUIRE(wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER);
  CHECK(n >= 2 && n <= 3);
  float logp = 1, value = 9;
  CHECK(wxai_policy_info(ai, &logp, &value) == 1);
  CHECK(logp <= 0);
  CHECK(value >= -1 && value <= 1);
  CHECK(wxai_answer_indices(ai, idx, 8) == n);
  for (size_t i = 0; i < n; ++i) CHECK(picks[i] == 21 + idx[i]);
  const auto yn = request(WX_REQ_YES_NO, 0, 0, 0, {}, false);
  wxai_on_message(ai, yn.data(), yn.size());
  CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER);
  CHECK(n == 1 && picks[0] <= 1);
  const auto opt = request(WX_REQ_SELECT_OPTION, 0, 1, 1, {7, 9}, false);
  wxai_on_message(ai, opt.data(), opt.size());
  CHECK(wxai_respond(ai, picks, 8, &n) == WXAI_ANSWER);
  CHECK(n == 1 && (picks[0] == 7 || picks[0] == 9));
  wxai_destroy(ai);
  // 온도를 주면 뽑는다: 같은 시드면 같은 답
  std::vector<uint32_t> runs[2];
  for (auto& run : runs) {
    wxai* a = make(11, 1.0f);
    for (int i = 0; i < 10; ++i) {
      wxai_on_message(a, sel.data(), sel.size());
      NN_REQUIRE(wxai_respond(a, picks, 8, &n) == WXAI_ANSWER);
      run.insert(run.end(), picks, picks + n);
      run.push_back(0);
    }
    wxai_destroy(a);
  }
  CHECK(runs[0] == runs[1]);
  // 안 맞는 파일은 쓰지 않고 오류를 남긴다
  wxai_options bad{};
  bad.card_reader = wxfuzz::read_real_card;
  bad.policy = reinterpret_cast<const uint8_t*>(blob.data());
  bad.n_policy = 20;
  wxai* b = wxai_create(&bad);
  CHECK(!std::string(wxai_error(b)).empty());
  wxai_destroy(b);
}

TEST_CASE("ai: 신경망 토큰 — 시그니의 정면 비었음, 내 덱에 남은 카드", "ai-design 3-7: 공개 사실(정면은 존 링크 core/src/zone.cpp, 덱 리스트 − 본 카드)") {
  constexpr uint32_t kVanilla = 1860, kHell = 2549, kLrig5 = 3228;
  AiBoard b({kVanilla, kVanilla, kVanilla, kVanilla, kHell});
  b.put(kLrig5, 0, "lrig_center");
  b.put(kLrig5, 1, "lrig_center");
  b.put(kVanilla, 0, "hand");
  b.put(kVanilla, 0, "trash");
  b.put(kVanilla, 0, "signi_center");
  b.put(kHell, 1, "signi_left");        // 정면 = 내 signi_right(빔)
  b.put(kVanilla, 1, "signi_center");  // 정면 = 내 signi_center
  b.begin(0);
  std::vector<wxai_token> toks(wxai_tokens(b.ai, nullptr, 0, nullptr, 0));
  wxai_tokens(b.ai, nullptr, 0, toks.data(), toks.size());
  int front[2] = {-1, -1};
  std::map<uint32_t, float> deck;
  size_t first_deck = toks.size(), last_card = 0;
  for (size_t i = 0; i < toks.size(); ++i) {
    const auto& t = toks[i];
    if (t.type == WXAI_TOKEN_CARD) last_card = i;
    if (t.type == WXAI_TOKEN_DECK) {
      deck[t.cid] = t.f[71];
      first_deck = std::min(first_deck, i);
    }
    if (t.type == WXAI_TOKEN_CARD && t.f[1] == 0 && t.f[18 + 0] == 1) front[0] = static_cast<int>(t.f[70]);  // 상대 왼쪽
    if (t.type == WXAI_TOKEN_CARD && t.f[1] == 0 && t.f[18 + 1] == 1) front[1] = static_cast<int>(t.f[70]);  // 상대 가운데
  }
  CHECK(front[0] == 1);
  CHECK(front[1] == 0);
  // 1860: 4장 − 패·트래시·장 3장 = 1, 2549: 1(상대 것은 안 센다)
  CHECK(deck.size() == 2);
  CHECK(deck[kVanilla] == 0.25f);
  CHECK(deck[kHell] == 0.25f);
  CHECK(first_deck > last_card);  // 카드 다음, 후보 앞
  CHECK(toks[first_deck + deck.size()].type == WXAI_TOKEN_OPTION);
}

TEST_CASE("ai: 신경망 기록은 배우는 자리만, 버전 2(차례별 log 확률)", "ai-design 3-7: 리그 대전, PPO 재료") {
  const std::string dir = (std::filesystem::temp_directory_path() / "wx_nn_record_case").string();
  std::filesystem::remove_all(dir);
  std::filesystem::create_directories(dir);
  wxnn::Options o;
  o.games = 2;
  o.seed = 5;
  o.out = dir + "/r.wxn1";
  o.policy = std::string(WX_CASES_DIR) + "/nn/parity.wxn";
  o.policy_temp = 1;
  o.rule_frac = 1;  // 늘 지금 AI 상대: 배우는 자리 하나만 기록
  NN_REQUIRE(wxnn::run_record(o) == 2);
  const std::string b = read_bin(o.out);
  NN_REQUIRE(b.size() > 12);
  uint32_t ver = 0;
  std::memcpy(&ver, b.data() + 8, 4);
  CHECK(b.compare(0, 4, "WXN1") == 0);
  CHECK(ver == 2);
  // 첫 판의 결정은 모두 같은 자리(배우는 자리)이고 신경망의 답이다
  size_t pos = 12 + 17;
  uint32_t n_dec = 0;
  std::memcpy(&n_dec, b.data() + 12 + 13, 4);
  CHECK(n_dec > 0);
  int seat0 = -1;
  bool same = true, by_nn = true;
  for (uint32_t i = 0; i < n_dec && pos + 12 <= b.size(); ++i) {
    const uint8_t seat = static_cast<uint8_t>(b[pos]);
    uint16_t T = 0, K = 0;
    std::memcpy(&T, b.data() + pos + 6, 2);
    std::memcpy(&K, b.data() + pos + 10, 2);
    if (seat0 < 0) seat0 = seat;
    same = same && seat == seat0;
    pos += 12 + 2 * K;
    by_nn = by_nn && b[pos] == 1;
    const uint8_t ns = static_cast<uint8_t>(b[pos + 6]);
    pos += 7 + 4 * ns;
    size_t nnz = 0;
    for (uint16_t t = 0; t < T; ++t) nnz += static_cast<uint8_t>(b[pos + 13 * T + t]);
    pos += 14 * static_cast<size_t>(T) + 3 * nnz;
  }
  CHECK(same);
  CHECK(by_nn);
  // 버전 1 파일에는 이어 쓰지 않는다
  std::string v1 = b.substr(0, 12);
  v1[8] = 1;
  std::ofstream(dir + "/old.wxn1", std::ios::binary) << v1;
  o.out = dir + "/old.wxn1";
  CHECK(wxnn::run_record(o) == 0);
  std::filesystem::remove_all(dir);
}

TEST_CASE("ai: 디바 시작 루리그 — 그로우할 카드가 있는 루리그를 센터로, 3체로 시작한다(규칙 AI·신경망)",
          "faq.txt 「ゲーム開始時」 1, 신경망이 WXDi-D02 アンジュ 덱에서 リゼ 1체로 시작해 레벨 0에 갇혔다(2026-12-15)") {
  constexpr uint32_t kAnge = 635, kRize = 312;
  for (const std::string& policy : {std::string(), std::string(WX_CASES_DIR) + "/nn/parity.wxn"}) {
    std::string why;
    NN_REQUIRE(wxaimatch::set_policy(policy, "", 0, why));
    wxaimatch::Summary sum;
    std::vector<uint8_t> view;
    wxaimatch::play(3, "WXDi-D02_ange", "WXDi-D02_rize", true, 0, why, sum, &view);  // 시험용 망은 판이 안 끝나도 된다: 시작 배치만 본다
    // 전체 뷰를 다시 놓아 보며 각 자리 센터에 처음 놓인 카드와 어시스트 수를 본다
    wxframe::FieldModel f;
    uint32_t center[2] = {}, assists[2] = {};
    for (size_t pos = 0; pos + 4 <= view.size();) {
      uint32_t len = 0;
      std::memcpy(&len, view.data() + pos, 4);
      f.apply(view.data() + pos, len + 4);
      pos += len + 4;
      for (const auto& z : f.zones()) {
        if (z.owner > 1 || f.zone(z.id).empty()) continue;
        if (z.name == "lrig_center" && !center[z.owner]) center[z.owner] = f.card(f.zone(z.id).front())->cid;
        if (z.name.rfind("lrig_assist", 0) == 0) assists[z.owner] |= 1u << (z.name == "lrig_assist_left" ? 0 : 1);
      }
    }
    CHECK(center[0] == kAnge);
    CHECK(center[1] == kRize);
    CHECK(assists[0] == 3 && assists[1] == 3);
  }
  std::string why;
  wxaimatch::set_policy("", "", 0, why);
}
