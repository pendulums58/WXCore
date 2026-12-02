// AI와 대전(혼자 하기). AI는 P2 자리의 뷰 메시지와 그 뷰의 UPDATE만 받는다(Game::on_message, 온라인 게스트와 같은 정보).
// AI 차례에는 잠깐 쉰 뒤 답해서 행동이 보이게 한다
#include <fstream>
#include <iterator>

#include "view.h"
#include "wx_ai.h"

namespace wxframe {

namespace {

int read_card(void* user, uint32_t cid, wx_card_data* out) {
  return static_cast<wxtest::CardDb*>(user)->fill(cid, out) ? 1 : 0;
}

const char* read_ja(void* user, uint32_t cid) { return static_cast<wxtest::CardDb*>(user)->ability_ja(cid).c_str(); }

constexpr int kMaxAnswers = 50000;  // 요청 하나에 낼 수 있는 응답 수(wxai의 후보 한도보다 크게)

}  // namespace

void App::ai_start(const wxtest::DeckFile& deck, const std::string& deck_name) {
  ai_deck_.assign(deck.main.begin(), deck.main.end());
  ai_deck_.insert(ai_deck_.end(), deck.lrig.begin(), deck.lrig.end());
  // 가중치는 데이터 폴더의 ai/data/weights.json(없으면 기본값)
  std::ifstream f(wxtest::data_dir() + "/ai/data/weights.json", std::ios::binary);
  ai_weights_.assign(std::istreambuf_iterator<char>(f), {});
  // 덱 전용 로직: 데이터 폴더의 ai/executors/<덱 파일 이름>.lua(없으면 점수 함수만)
  std::ifstream x(wxtest::data_dir() + "/ai/executors/" + deck_name + ".lua", std::ios::binary);
  ai_executor_.assign(std::istreambuf_iterator<char>(x), {});
  ai_deck_name_ = deck_name;
  wxai_options o{};
  o.seed = seed_ * 2 + 1;
  o.player = kAiSeat;
  o.card_reader = read_card;
  o.text_reader = read_ja;
  o.card_user = &db_;
  o.deck = ai_deck_.data();
  o.n_deck = ai_deck_.size();
  o.weights_json = ai_weights_.empty() ? nullptr : ai_weights_.c_str();
  o.executor_lua = ai_executor_.empty() ? nullptr : ai_executor_.c_str();
  o.executor_name = ai_deck_name_.c_str();
  ai_ = wxai_create(&o);
  ai_serial_ = 0;
  if (*wxai_error(ai_)) chat_view_.push_back({"AI", std::string("executor 오류(점수 함수만 쓴다): ") + wxai_error(ai_), true});
  game_.on_message = [this](int view, const uint8_t* m, size_t len) {
    if (ai_ && view == kAiSeat) wxai_on_message(ai_, m, len);
  };
}

void App::ai_stop() {
  if (!ai_) return;
  if (!online()) game_.on_message = nullptr;
  wxai_destroy(ai_);
  ai_ = nullptr;
}

void App::ai_step() {
  const auto& r = game_.request();
  if (!r || r->player != kAiSeat || game_.ended()) return;
  const double now = ImGui::GetTime();
  if (ai_serial_ != game_.request_serial()) {
    ai_serial_ = game_.request_serial();
    ai_t0_ = now;
  }
  if (now - ai_t0_ < ai_delay_) return;
  ai_answer();
}

void App::ai_answer() {
  std::vector<uint32_t> picks(4096);
  for (int a = 0; a < kMaxAnswers; ++a) {
    size_t n = 0;
    const int res = wxai_respond(ai_, picks.data(), picks.size(), &n);
    if (res == WXAI_ANSWER) {
      if (game_.respond(std::vector<uint32_t>(picks.begin(), picks.begin() + static_cast<std::ptrdiff_t>(n)))) return;
    } else if (res == WXAI_CANCEL) {
      if (game_.cancel()) return;
    } else {
      break;
    }
  }
  // 합법 응답을 못 냈다(코어·스크립트 쪽 문제). 사람이 대신 고를 수 있게 AI를 멈춘다
  chat_view_.push_back({"AI", "이 요청에 답하지 못해 멈췄습니다. 이제 P2도 직접 고릅니다", true});
  ai_stop();
}

void App::ai_undo() {
  // 마지막 응답이 AI 것이면 사람의 요청이 나올 때까지 더 되돌린다
  if (!game_.undo()) return;
  for (int i = 0; i < 200 && game_.request() && game_.request()->player == kAiSeat; ++i)
    if (!game_.undo()) break;
}

}  // namespace wxframe
