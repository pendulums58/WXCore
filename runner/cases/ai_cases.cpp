// 대전 AI(wx_ai.h) 케이스. 만든 요청 메시지를 넘겨 응답·재시도·결정론을 본다
#include <algorithm>
#include <set>
#include <vector>

#include "ai_match.h"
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
