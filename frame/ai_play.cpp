// AI와 대전(혼자 하기). P2를 AI가 맡고, 관전이면 P1도 AI가 맡는다(AI끼리 두는 걸 보며 실수를 찾는다).
// AI는 자기 자리의 뷰 메시지와 그 뷰의 UPDATE만 받는다(Game::on_message, 온라인 게스트와 같은 정보).
// AI 차례에는 잠깐 쉰 뒤 답해서 행동이 보이게 한다
#include <algorithm>
#include <cstdio>
#include <fstream>
#include <iterator>

#include "view.h"
#include "wx_ai.h"

#include "strings.h"
namespace wxframe {

namespace {

int read_card(void* user, uint32_t cid, wx_card_data* out) {
  return static_cast<wxtest::CardDb*>(user)->fill(cid, out) ? 1 : 0;
}

const char* read_ja(void* user, uint32_t cid) { return static_cast<wxtest::CardDb*>(user)->ability_ja(cid).c_str(); }
const char* read_desc_ja(void* user, uint32_t desc) { return static_cast<wxtest::CardDb*>(user)->desc_ja(desc).c_str(); }

std::string read_file(const std::string& path) {
  std::ifstream f(path, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

constexpr int kMaxAnswers = 50000;  // 요청 하나에 낼 수 있는 응답 수(wxai의 후보 한도보다 크게)

}  // namespace

void App::ai_start(int seat, const wxtest::DeckFile& deck, const std::string& deck_name) {
  AiSeat& a = ai_[seat];
  a.deck.assign(deck.main.begin(), deck.main.end());
  a.deck.insert(a.deck.end(), deck.lrig.begin(), deck.lrig.end());
  // 가중치는 데이터 폴더의 ai/data/weights.json(없으면 기본값), 덱 전용 로직은 ai/executors/<덱 파일 이름>.lua(없으면 점수 함수만)
  a.weights = read_file(wxtest::data_dir() + "/ai/data/weights.json");
  a.executor = read_file(wxtest::data_dir() + "/ai/executors/" + deck_name + ".lua");
  a.card_values = read_file(wxtest::data_dir() + "/ai/data/card_values.json");  // 카드 점수표(없으면 끔)
  a.action_tags = read_file(wxtest::data_dir() + "/ai/data/action_tags.json");  // 행동 태그(없으면 힌트 칸만)
  a.action_model = read_file(wxtest::data_dir() + "/ai/data/action_model.json");  // 행동 이득 모델(없으면 끔)
  a.policy = read_file(wxtest::data_dir() + "/ai/data/policy.wxn");  // 신경망 정책(ai-design 3-7). 있으면 위 판단 대신 이걸로 둔다
  a.name = deck_name;
  wxai_options o{};
  o.seed = seed_ * 2 + 1 + static_cast<uint64_t>(seat);
  o.player = static_cast<uint8_t>(seat);
  o.card_reader = read_card;
  o.text_reader = read_ja;
  o.desc_reader = read_desc_ja;
  o.card_user = &db_;
  o.deck = a.deck.data();
  o.n_deck = a.deck.size();
  o.weights_json = a.weights.empty() ? nullptr : a.weights.c_str();
  o.executor_lua = a.executor.empty() ? nullptr : a.executor.c_str();
  o.executor_name = a.name.c_str();
  o.card_values_json = a.card_values.empty() ? nullptr : a.card_values.c_str();
  o.action_tags_json = a.action_tags.empty() ? nullptr : a.action_tags.c_str();
  o.action_model_json = a.action_model.empty() ? nullptr : a.action_model.c_str();
  o.policy = a.policy.empty() ? nullptr : reinterpret_cast<const uint8_t*>(a.policy.data());
  o.n_policy = a.policy.size();
  a.ai = wxai_create(&o);
  if (*wxai_error(a.ai))
    chat_view_.push_back({"AI", "P" + std::to_string(seat + 1) + wxstr(1010) + wxai_error(a.ai), true});
  ai_serial_ = 0;
  game_.on_message = [this](int view, const uint8_t* m, size_t len) {
    if (view < 2 && ai_[view].ai) wxai_on_message(ai_[view].ai, m, len);
  };
}

void App::ai_stop(int seat) {
  if (!ai_[seat].ai) return;
  wxai_destroy(ai_[seat].ai);
  ai_[seat].ai = nullptr;
  if (!ai_active() && !online()) game_.on_message = nullptr;
}

void App::ai_stop() {
  ai_stop(0);
  ai_stop(1);
}

void App::ai_step() {
  const auto& r = game_.request();
  if (!r || r->player > 1 || !ai_[r->player].ai || game_.ended() || ai_paused_) return;
  const double now = ImGui::GetTime();
  if (ai_serial_ != game_.request_serial()) {
    ai_serial_ = game_.request_serial();
    ai_t0_ = now;
  }
  if (now - ai_t0_ < ai_delay_) return;
  ai_answer();
}

void App::ai_answer() {
  const int seat = game_.request() ? game_.request()->player : -1;
  if (seat < 0 || seat > 1 || !ai_[seat].ai) return;
  const Request r = *game_.request();  // 응답하면 요청이 바뀌므로 복사해 둔다
  std::vector<uint32_t> picks(4096);
  for (int a = 0; a < kMaxAnswers; ++a) {
    size_t n = 0;
    const int res = wxai_respond(ai_[seat].ai, picks.data(), picks.size(), &n);
    if (res == WXAI_ANSWER) {
      if (ai_explain_) ai_explain(seat, r);  // 받아들여지기 전에(받아들여지면 AI가 새 요청을 받는다)
      if (game_.respond(std::vector<uint32_t>(picks.begin(), picks.begin() + static_cast<std::ptrdiff_t>(n)))) return;
    } else if (res == WXAI_CANCEL) {
      if (game_.cancel()) return;
    } else {
      break;
    }
  }
  // 합법 응답을 못 냈다(코어·스크립트 쪽 문제). 사람이 대신 고를 수 있게 그 자리의 AI를 멈춘다
  chat_view_.push_back({"AI", "P" + std::to_string(seat + 1) + wxstr(1009), true});
  ai_stop(seat);
}

void App::ai_explain(int seat, const Request& r) {
  if (r.type != WX_REQ_SELECT_ACTION && r.type != WX_REQ_SELECT_CARDS) return;
  std::vector<wxai_explain_row> rows(wxai_explain(ai_[seat].ai, nullptr, 0));
  if (rows.empty() || wxai_explain(ai_[seat].ai, rows.data(), rows.size()) != rows.size()) return;
  // 고른 것 먼저, 그다음 점수 높은 순으로 몇 개
  std::stable_sort(rows.begin(), rows.end(), [](const auto& a, const auto& b) {
    return a.picked != b.picked ? a.picked > b.picked : a.total > b.total;
  });
  constexpr size_t kShow = 4;
  std::string line = r.type == WX_REQ_SELECT_ACTION ? wxstr(1008) : wxstr(1007);
  for (size_t i = 0; i < rows.size() && i < kShow; ++i) {
    const auto& e = rows[i];
    if (e.option >= r.options.size()) continue;
    const ReqOption& o = r.options[e.option];
    const std::string name = r.type == WX_REQ_SELECT_ACTION ? action_label(o) : game_.card_label(viewer_, o.handle);
    line += std::string("\n") + (e.picked ? "> " : "   ") + name;
    if (e.direct) {
      line += wxstr(1006);
      continue;
    }
    char buf[160];
    std::snprintf(buf, sizeof buf, wxstr(1005), e.total, e.rule);
    line += buf;
    const std::pair<const char*, double> parts[] = {{wxstr(1004), e.table}, {wxstr(1003), e.combo}, {wxstr(1002), e.model}, {"exec", e.exec}};
    for (const auto& [label, v] : parts)
      if (v > 0.05 || v < -0.05) {
        std::snprintf(buf, sizeof buf, " · %s %+.1f", label, v);
        line += buf;
      }
  }
  if (rows.size() > kShow) line += wxstr(1001) + std::to_string(rows.size()) + wxstr(1000);
  chat_view_.push_back({"AI P" + std::to_string(seat + 1), line});
}

void App::ai_undo() {
  // 관전(양쪽 AI)이면 한 단계만. 아니면 마지막 응답이 AI 것일 때 사람의 요청이 나올 때까지 더 되돌린다
  if (!game_.undo()) return;
  if (ai_[0].ai && ai_[1].ai) {
    ai_paused_ = true;  // 되돌린 자리에서 바로 다시 두지 않게
    return;
  }
  for (int i = 0; i < 200 && game_.request() && game_.request()->player <= 1 && ai_[game_.request()->player].ai; ++i)
    if (!game_.undo()) break;
}

}  // namespace wxframe
