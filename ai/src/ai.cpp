// AI 코어. 뷰 메시지로 장을 따라가고(FieldModel), 요청마다 합법 응답을 낸다.
// 첫 응답은 판단(Brain, 점수 함수)으로 고르고, 거부되면 기본값 → 무작위 → 조합 차례로 다시 낸다.
#include "wx_ai.h"

#include <algorithm>
#include <cstdio>
#include <map>
#include <set>
#include <string>
#include <vector>

#include "ai_brain.h"
#include "ai_request.h"
#include "ai_rng.h"
#include "ai_tags.h"
#include "ai_weights.h"
#include "field_model.h"
#include "wx_api.h"

namespace {

constexpr int kRandomTries = 200;     // 거부된 뒤 무작위로 다시 내 보는 횟수
constexpr int kMaxExhaustive = 20000;  // 그다음 조합을 차례로 내 보는 횟수

}  // namespace

struct wxai {
  wxai_options opt{};
  wxai_impl::Rng rng;
  wxframe::FieldModel field;
  wxai_impl::Brain brain;
  wxai_impl::Request req;
  bool has_req = false;
  bool answered = false;  // 이 요청에 응답을 냈다(새 요청 없이 다시 불리면 거부된 것)
  int attempt = 0;
  std::set<std::vector<uint32_t>> tried;
  // 조합 차례로 내기(에나 지불처럼 검증이 까다로운 요청)
  uint32_t combo_k = 0;
  std::vector<bool> combo_sel;
  bool combo_started = false, combo_done = false, cancel_sent = false;
  bool from_brain = false;  // 마지막으로 낸 답이 판단(brain.choose)의 답이다(판단 보기)
  int combo_tries = 0;
  uint64_t rejections = 0;
  std::string load_error;

  // 선택지 하나를 응답 값으로(SELECT_CARDS는 handle, SELECT_ACTION은 번호, 그 외 값)
  uint32_t pick_value(size_t i) const {
    if (req.type == WX_REQ_SELECT_CARDS) return req.options[i].handle;
    if (req.type == WX_REQ_SELECT_ACTION) return static_cast<uint32_t>(i);
    if (req.type == WX_REQ_YES_NO) return static_cast<uint32_t>(i);
    return req.options[i].value;
  }
  size_t option_count() const { return req.type == WX_REQ_YES_NO ? 2 : req.options.size(); }
  uint32_t lo() const { return req.type == WX_REQ_YES_NO ? 1 : std::min<uint32_t>(req.min, hi()); }
  uint32_t hi() const {
    return req.type == WX_REQ_YES_NO ? 1 : std::min<uint32_t>(req.max, static_cast<uint32_t>(option_count()));
  }

  // 행동 태그 키(러너 ai_match.cpp와 같은 규칙): 내 요청의 source_desc가 바뀌면 다시 센다
  uint32_t run_desc = 0;
  std::map<uint32_t, uint32_t> run_n;

  void new_request(const wxai_impl::Request& r) {
    req = r;
    if (r.source_desc != run_desc) {
      run_desc = r.source_desc;
      run_n.clear();
    }
    if (r.type == WX_REQ_SELECT_CARDS) req.nth = run_n[r.hint]++;
    has_req = true;
    answered = false;
    attempt = 0;
    tried.clear();
    combo_started = combo_done = cancel_sent = false;
    combo_tries = 0;
  }

  std::vector<uint32_t> random_picks() {
    const uint32_t k = lo() + rng.below(hi() - lo() + 1);
    std::vector<size_t> idx(option_count());
    for (size_t i = 0; i < idx.size(); ++i) idx[i] = i;
    rng.shuffle(idx);
    std::vector<uint32_t> out;
    for (uint32_t i = 0; i < k; ++i) out.push_back(pick_value(idx[i]));
    return out;
  }

  // 판단이 안 설 때의 합법 기본값: 앞에서부터 최소 개수
  std::vector<uint32_t> default_picks() const {
    std::vector<uint32_t> out;
    for (uint32_t i = 0; i < lo(); ++i) out.push_back(pick_value(i));
    return out;
  }

  // 첫 응답. 판단이 못 고르거나 모양이 안 맞으면 무작위
  std::vector<uint32_t> choose() {
    if (opt.flags & WXAI_FLAG_RANDOM || !brain.enabled()) return random_picks();
    std::vector<uint32_t> out;
    if (!brain.choose(field, req, rng, out) || out.size() < lo() || out.size() > hi()) return random_picks();
    std::vector<uint32_t> sorted = out;
    std::sort(sorted.begin(), sorted.end());
    if (std::adjacent_find(sorted.begin(), sorted.end()) != sorted.end()) return random_picks();
    from_brain = true;
    return out;
  }

  bool next_combo(std::vector<uint32_t>& out) {
    const size_t n = option_count();
    while (!combo_done) {
      if (!combo_started) {
        combo_started = true;
        combo_k = lo();
        combo_sel.assign(n, false);
        std::fill(combo_sel.begin(), combo_sel.begin() + combo_k, true);
      } else if (!std::prev_permutation(combo_sel.begin(), combo_sel.end())) {
        if (++combo_k > hi()) {
          combo_done = true;
          break;
        }
        combo_sel.assign(n, false);
        std::fill(combo_sel.begin(), combo_sel.begin() + combo_k, true);
      }
      if (++combo_tries > kMaxExhaustive) combo_done = true;
      out.clear();
      for (size_t i = 0; i < n; ++i)
        if (combo_sel[i]) out.push_back(pick_value(i));
      if (!tried.count(out)) return true;
    }
    return false;
  }

  // 아직 안 낸 다음 후보. 없으면 false
  bool next_candidate(std::vector<uint32_t>& out) {
    from_brain = false;
    while (attempt < 2 + kRandomTries) {
      const int a = attempt++;
      out = a == 0 ? choose() : a == 1 ? default_picks() : random_picks();
      if (!tried.count(out)) return true;
    }
    return next_combo(out);
  }
};

extern "C" {

wxai* wxai_create(const wxai_options* opt) {
  if (!opt || opt->player > 1) return nullptr;
  auto* ai = new wxai;
  ai->opt = *opt;
  ai->rng.seed(opt->seed);
  std::vector<uint32_t> deck(opt->deck, opt->deck + (opt->deck ? opt->n_deck : 0));
  ai->brain.setup(opt->player, opt->card_reader, opt->text_reader, opt->card_user, deck, opt->weights_json);
  ai->brain.set_desc_reader(opt->desc_reader);
  if (opt->card_values_json) ai->brain.set_card_values(opt->card_values_json);
  if (opt->action_tags_json) ai->brain.set_action_tags(opt->action_tags_json);
  if (opt->action_model_json) ai->brain.set_action_model(opt->action_model_json);
  if (opt->executor_lua)
    ai->brain.set_executor(opt->executor_lua, opt->executor_name ? opt->executor_name : "executor", ai->load_error);
  return ai;
}

void wxai_destroy(wxai* ai) { delete ai; }

void wxai_on_message(wxai* ai, const uint8_t* msg, size_t len) {
  if (!ai || !msg || len < 6) return;
  ai->field.apply(msg, len);
  const uint16_t type = static_cast<uint16_t>(msg[4] | msg[5] << 8);
  if (type == WX_MSG_RESET) {
    ai->has_req = false;
  } else if (type == WX_MSG_REQUEST) {
    wxai_impl::Request r;
    if (wxai_impl::parse_request(msg, len, r) && r.player == ai->opt.player) ai->new_request(r);
  } else if (type == WX_MSG_WIN) {
    ai->has_req = false;
  }
}

void wxai_on_messages(wxai* ai, const uint8_t* buf, size_t len) {
  size_t pos = 0;
  while (pos + 6 <= len) {
    const size_t size = buf[pos] | buf[pos + 1] << 8 | buf[pos + 2] << 16 | static_cast<size_t>(buf[pos + 3]) << 24;
    if (pos + 4 + size > len) break;
    wxai_on_message(ai, buf + pos, 4 + size);
    pos += 4 + size;
  }
}

int wxai_respond(wxai* ai, uint32_t* picks, size_t cap, size_t* n) {
  if (n) *n = 0;
  if (!ai || !ai->has_req) return WXAI_NO_REQUEST;
  if (ai->answered) {
    ++ai->rejections;
    ai->answered = false;
    if (ai->req.type == WX_REQ_SELECT_ACTION) ai->brain.on_failed(ai->req);
  }
  std::vector<uint32_t> out;
  if (!ai->next_candidate(out)) {
    if (ai->req.cancelable && !ai->cancel_sent) {
      ai->cancel_sent = true;
      ai->brain.on_failed(ai->req);  // 그 행동은 이 턴에 다시 고르지 않는다
      return WXAI_CANCEL;
    }
    return WXAI_GIVE_UP;
  }
  if (out.size() > cap || (!out.empty() && !picks)) return WXAI_GIVE_UP;
  ai->tried.insert(out);
  ai->answered = true;
  std::copy(out.begin(), out.end(), picks);
  if (n) *n = out.size();
  return WXAI_ANSWER;
}

uint64_t wxai_rejections(const wxai* ai) { return ai ? ai->rejections : 0; }

size_t wxai_explain(wxai* ai, wxai_explain_row* out, size_t cap) {
  if (!ai || !ai->answered || !ai->from_brain) return 0;
  const auto& rows = ai->brain.explain();
  if (!out || cap < rows.size()) return rows.size();
  for (size_t i = 0; i < rows.size(); ++i) {
    const auto& e = rows[i];
    out[i] = wxai_explain_row{e.option, e.picked, e.direct, e.rule, e.table, e.combo, e.model, e.exec, e.total};
  }
  return rows.size();
}

size_t wxai_features(wxai* ai, float* out, size_t cap) {
  const size_t n = wxai_impl::Brain::kFeatures;
  if (!ai || !out || cap < n) return n;
  ai->brain.features(ai->field, out);
  return n;
}

const char* wxai_feature_name(size_t i) { return wxai_impl::Brain::feature_name(i); }

size_t wxai_option_info(wxai* ai, size_t i, uint8_t* kind, uint32_t* cid) {
  if (!ai || !ai->has_req) return 0;
  const auto& opts = ai->req.options;
  if (i < opts.size()) {
    const wx_card_info* c = opts[i].handle ? ai->field.card(opts[i].handle) : nullptr;
    if (kind) *kind = opts[i].kind;
    if (cid) *cid = wxai_impl::table_cid(opts[i], c ? c->cid : 0);
  }
  return opts.size();
}

uint8_t wxai_option_pick(wxai* ai, size_t i, uint32_t* handle) {
  if (!ai || !ai->has_req || i >= ai->req.options.size()) return 0;
  if (handle) *handle = ai->req.options[i].handle;
  return ai->brain.pick_kind(ai->field, ai->req, i);
}

size_t wxai_pick_features(wxai* ai, size_t i, float* out, size_t cap) {
  const size_t n = wxai_impl::Brain::kPickFeatures;
  if (!ai || !out || cap < n) return n;
  if (!ai->has_req || i >= ai->req.options.size()) {
    std::fill(out, out + n, 0.0f);
    return n;
  }
  ai->brain.pick_features(ai->field, ai->req, i, out);
  return n;
}

const char* wxai_pick_feature_name(size_t i) { return wxai_impl::Brain::pick_feature_name(i); }

size_t wxai_option_features(wxai* ai, size_t i, float* out, size_t cap) {
  const size_t n = wxai_impl::Brain::kOptionFeatures;
  if (!ai || !out || cap < n) return n;
  if (!ai->has_req) {
    std::fill(out, out + n, 0.0f);
    return n;
  }
  ai->brain.option_features(ai->field, ai->req, i, out);
  return n;
}

const char* wxai_option_feature_name(size_t i) { return wxai_impl::Brain::option_feature_name(i); }

int wxai_tag_of(const char* func) { return wxai_impl::tag_of(func); }

const char* wxai_tag_name(int tag) { return wxai_impl::tag_info(tag).name; }

int wxai_pick_tag(const char* const* funcs, const int* counts, size_t n) { return wxai_impl::pick_tag(funcs, counts, n); }

void wxai_override_action(wxai* ai, uint8_t kind, uint32_t cid) {
  if (ai) ai->brain.override_pick(kind, cid);
}

int wxai_take_action(wxai* ai, uint8_t* kind, uint32_t* cid) {
  if (!ai) return 0;
  const auto p = ai->brain.take_pick();
  if (kind) *kind = p.kind;
  if (cid) *cid = p.cid;
  return p.set ? 1 : 0;
}

size_t wxai_default_weights(char* out, size_t cap) {
  std::string s = "{\"weights\": {";
  bool first = true;
  const wxai_impl::Weights defaults;  // 범위 for에 임시 객체의 멤버를 바로 쓰면 C++20에서는 그 객체가 먼저 사라진다
  for (const auto& [k, v] : defaults.all()) {
    char num[64];
    std::snprintf(num, sizeof num, "%.17g", v);
    s += std::string(first ? "" : ", ") + "\"" + k + "\": " + num;
    first = false;
  }
  s += "}}";
  if (out && cap > s.size()) std::copy(s.c_str(), s.c_str() + s.size() + 1, out);
  return s.size();
}

const char* wxai_error(const wxai* ai) {
  if (!ai) return "";
  return !ai->load_error.empty() ? ai->load_error.c_str() : ai->brain.executor_error().c_str();
}

double wxai_debug_threat(wxai* ai, uint32_t handle) { return ai ? ai->brain.debug_threat(ai->field, handle) : 0; }

int wxai_debug_limit(wxai* ai) { return ai ? ai->brain.effective_limit(ai->field) : 0; }

size_t wxai_debug_arts(wxai* ai, uint32_t cid, char* out, size_t cap) {
  if (!ai || !out || !cap) return 0;
  const std::string s = ai->brain.profile(cid).describe();
  const size_t n = std::min(s.size(), cap - 1);
  std::copy(s.begin(), s.begin() + static_cast<std::ptrdiff_t>(n), out);
  out[n] = 0;
  return n;
}

}  // extern "C"
