// AI 대전. 코어는 공개 C API로, AI는 wx_ai.h로만 쓴다(프레임·aibot과 같은 길).
// AI에게는 그 자리 뷰의 메시지와, 그 뷰로 만든 UPDATE(효과가 반영된 파워 등. 온라인 게스트가 받는 것)만 넘긴다.
// 전체 뷰는 턴 수·승패·요청한 플레이어를 읽는 데만 쓴다
#include "ai_match.h"

#include <algorithm>
#include <chrono>
#include <cstdio>
#include <filesystem>
#include <map>
#include <fstream>
#include <mutex>
#include <iterator>

#include "card_db.h"
#include "field_model.h"
#include "fuzz.h"
#include "parallel.h"
#include "ai_props_reader.h"
#include "wx_ai.h"
#include "wx_api.h"

namespace wxaimatch {

namespace {

constexpr int kMaxSteps = 200000;
constexpr uint32_t kMaxTurns = 400;
constexpr int kMaxTurnRequests = 3000;  // 한 턴의 요청 수(능력이 끝없이 반복되는 판. 효과가 쌓여 걸음이 점점 느려진다)
constexpr int kMaxAnswers = 50000;  // 요청 하나에 낼 수 있는 응답 수(wxai의 후보 한도보다 크게)
bool g_trace = false;               // 전체 뷰 메시지·응답을 찍는다(실패한 시드를 볼 때)

void on_log(void* user, const char* msg) { static_cast<std::vector<std::string>*>(user)->push_back(msg); }

uint32_t u32(const uint8_t* p) { return p[0] | p[1] << 8 | p[2] << 16 | static_cast<uint32_t>(p[3]) << 24; }

bool load(const std::string& name, wxtest::DeckFile& out, std::string& why) {
  if (!wxfuzz::real_db().is_open()) {
    why = "카드 DB를 못 열었음";
    return false;
  }
  return wxtest::load_deck(wxtest::data_dir() + "/decks/" + name + ".json", wxfuzz::real_db(), out, why);
}

const wxai_card_props* read_props(void*, uint32_t cid) { return wxtest::ai_props(wxfuzz::real_db(), cid); }

// ai/data/weights.json(없으면 빈 문자열 → 기본값)
std::string g_weights_path;  // --weights(비우면 ai/data/weights.json)
bool g_guard_ab = false;     // --guard-ab
std::string g_weights_ab;    // --weights-ab: AI 자리(판마다 번갈아)만 쓰는 가중치 내용(특징 추가 전후 비교)
std::string g_card_values_ab;  // --card-values-ab: AI 자리만 쓰는 카드 점수표 내용(표끼리 비교)
std::string g_action_model_ab;  // --action-model-ab: AI 자리만 쓰는 행동 이득 모델 내용(표·모델을 같이 바꿔 비교)
// 신경망 정책(ai-design 3-7): --policy는 두 자리 모두, --policy-ab는 AI 자리만(파일 내용)
std::string g_policy, g_policy_ab;
float g_policy_temp = 0;

const std::string& weights_json() {
  static std::string text = [] {
    std::ifstream f(g_weights_path.empty() ? wxtest::data_dir() + "/ai/data/weights.json" : g_weights_path, std::ios::binary);
    return std::string(std::istreambuf_iterator<char>(f), {});
  }();
  return text;
}

// ai/data/card_values.json(카드 점수표, 없으면 빈 문자열)
std::string g_card_values_path;  // --card-values(비우면 ai/data/card_values.json)

const std::string& card_values_json() {
  static std::string text = [] {
    std::ifstream f(g_card_values_path.empty() ? wxtest::data_dir() + "/ai/data/card_values.json" : g_card_values_path,
                    std::ios::binary);
    return std::string(std::istreambuf_iterator<char>(f), {});
  }();
  return text;
}

// ai/data/action_tags.json(행동 태그, 없으면 빈 문자열)
std::string g_action_tags;
bool g_action_tags_read = false;

std::mutex g_action_tags_mu;  // 학습 대전은 여러 스레드가 같이 읽는다

const std::string& action_tags_json() {
  std::lock_guard<std::mutex> lk(g_action_tags_mu);
  if (!g_action_tags_read) {
    std::ifstream f(wxtest::data_dir() + "/ai/data/action_tags.json", std::ios::binary);
    g_action_tags.assign(std::istreambuf_iterator<char>(f), {});
    g_action_tags_read = true;
  }
  return g_action_tags;
}

// ai/data/action_model.json(행동 이득 모델, 없으면 빈 문자열). --fit-model이 쓴 뒤 다시 읽는다
std::string g_action_model;
bool g_action_model_read = false;
std::mutex g_action_model_mu;

const std::string& action_model_json() {
  std::lock_guard<std::mutex> lk(g_action_model_mu);
  if (!g_action_model_read) {
    std::ifstream f(wxtest::data_dir() + "/ai/data/action_model.json", std::ios::binary);
    g_action_model.assign(std::istreambuf_iterator<char>(f), {});
    g_action_model_read = true;
  }
  return g_action_model;
}

// 행동 태그 모으기: 최근 응답한 고르기(효과 처리 기록을 이것에 잇는다)
struct TagState {
  struct Pick {
    uint32_t desc = 0;
    bool option = false;
    std::string key;
    std::vector<uint32_t> handles;
  };
  TagLog* log = nullptr;
  std::vector<Pick> recent;  // 오래된 것부터, 최대 16개
};

void on_trace(void* user, const wx_trace* t) {
  auto& st = *static_cast<TagState*>(user);
  if (!t->desc) return;
  std::string f = t->func;
  if (f == "UpdatePower" && t->value) f += t->value > 0 ? "+" : "-";
  bool card_done = false, option_done = false;
  for (auto it = st.recent.rbegin(); it != st.recent.rend() && !(card_done && option_done); ++it) {
    if (it->desc != t->desc) continue;
    if (it->option && !option_done) {
      ++st.log->options[it->key][f];
      option_done = true;
    } else if (!it->option && !card_done && t->handle &&
               std::find(it->handles.begin(), it->handles.end(), t->handle) != it->handles.end()) {
      ++st.log->picks[it->key][f];
      card_done = true;
    }
  }
}

}  // namespace

void reload_action_tags() {
  std::lock_guard<std::mutex> lk(g_action_tags_mu);
  g_action_tags_read = false;
}

void set_card_values_path(const std::string& path) { g_card_values_path = path; }

namespace {

// ai/executors/<덱 파일 이름>.lua(없으면 빈 문자열)
std::string executor_of(const std::string& deck) {
  std::ifstream f(wxtest::data_dir() + "/ai/executors/" + deck + ".lua", std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

uint64_t mix(uint64_t z) {
  z += 0x9E3779B97F4A7C15ull;
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
  return z ^ (z >> 31);
}

}  // namespace

bool play(uint64_t seed, const std::string& deck0, const std::string& deck1, bool ai_vs_ai, int ai_seat,
          std::string& why, Summary& sum, std::vector<uint8_t>* all_view, Exec exec, const std::string* seat_weights,
          const std::function<void(int seat, wxai* ai)>* on_decision, Branch* branch, TagLog* tags,
          const std::function<void(int seat, wxai* ai)>* on_answer, const std::string* seat_policy) {
  wxtest::DeckFile deck[2];
  if (!load(deck0, deck[0], why) || !load(deck1, deck[1], why)) return false;

  std::vector<std::string> logs;
  wx_duel_options o{};
  o.schema_version = WX_SCHEMA_VERSION;
  o.seed = seed;
  o.first_player = 0xFF;
  o.card_reader = wxfuzz::read_real_card;
  o.script_reader = wxfuzz::read_real_script;
  o.log_handler = on_log;
  o.user = &logs;
  wx_duel* duel = nullptr;
  if (wx_create_duel(&o, &duel) != WX_OK) {
    why = "대전 생성 실패";
    return false;
  }
  wxai* ai[2]{};
  struct Destroy {
    wx_duel* d;
    wxai** ai;
    ~Destroy() {
      wxai_destroy(ai[0]);
      wxai_destroy(ai[1]);
      wx_destroy_duel(d);
    }
  } destroy{duel, ai};
  bool judged[2];  // 판단하는 AI 자리(랜덤이 아닌 자리). 통계는 이 자리만
  std::vector<uint32_t> lists[2];
  std::string exec_code[2];
  const std::string names[2] = {deck0, deck1};
  for (uint8_t p = 0; p < 2; ++p) {
    judged[p] = ai_vs_ai || p == ai_seat;
    wxai_options ao{};
    ao.seed = mix(seed * 2 + p);
    ao.player = p;
    ao.flags = judged[p] ? 0 : WXAI_FLAG_RANDOM;
    if (g_guard_ab && p != ai_seat) ao.flags |= WXAI_FLAG_NO_GUARD;
    ao.card_reader = wxfuzz::read_real_card;
    ao.props_reader = read_props;
    lists[p].assign(deck[p].main.begin(), deck[p].main.end());
    lists[p].insert(lists[p].end(), deck[p].lrig.begin(), deck[p].lrig.end());
    ao.deck = lists[p].data();
    ao.n_deck = lists[p].size();
    ao.weights_json = weights_json().empty() ? nullptr : weights_json().c_str();
    if (!g_weights_ab.empty() && p == ai_seat) ao.weights_json = g_weights_ab.c_str();
    if (seat_weights) ao.weights_json = seat_weights[p].c_str();
    if (judged[p] && (exec == Exec::On || (exec == Exec::AB && p == ai_seat))) exec_code[p] = executor_of(names[p]);
    ao.executor_lua = exec_code[p].empty() ? nullptr : exec_code[p].c_str();
    ao.executor_name = names[p].c_str();
    ao.card_values_json = card_values_json().empty() ? nullptr : card_values_json().c_str();
    if (!g_card_values_ab.empty() && p == ai_seat) ao.card_values_json = g_card_values_ab.c_str();
    ao.action_tags_json = action_tags_json().empty() ? nullptr : action_tags_json().c_str();
    ao.action_model_json = action_model_json().empty() ? nullptr : action_model_json().c_str();
    if (!g_action_model_ab.empty() && p == ai_seat) ao.action_model_json = g_action_model_ab.c_str();
    const std::string& pol = seat_policy ? seat_policy[p] : !g_policy_ab.empty() && p == ai_seat ? g_policy_ab : g_policy;
    if (judged[p] && !pol.empty()) {
      ao.policy = reinterpret_cast<const uint8_t*>(pol.data());
      ao.n_policy = pol.size();
      ao.policy_temp = g_policy_temp;
    }
    ai[p] = wxai_create(&ao);
    if (*wxai_error(ai[p])) {
      why = std::string(ao.policy ? "" : "executor: ") + wxai_error(ai[p]);
      return false;
    }
    wx_add_deck(duel, p, deck[p].main.data(), deck[p].main.size(), deck[p].lrig.data(), deck[p].lrig.size());
  }
  TagState tag_state;
  tag_state.log = tags;
  if (tags) wx_set_trace(duel, on_trace, &tag_state);
  wx_start(duel);

  uint32_t turns = 0;
  int turn_requests = 0;
  int decisions = 0;             // 판단 자리의 행동 선택 수(갈라 보기 번호)
  uint32_t branch_turn = 0;      // 갈라진 턴
  bool won = false;
  uint8_t winner = 0, req_player = 0;
  uint32_t req_hint = 0, req_min = 0, req_max = 0, req_n = 0;
  uint8_t req_type = 0;
  bool has_req = false;
  // 행동 태그 키(wxai와 같은 규칙): 자리마다 요청의 source_desc가 바뀌면 다시 센다
  uint32_t req_desc = 0, req_nth = 0, run_desc[2]{};
  std::map<uint32_t, uint32_t> run_n[2];
  std::vector<uint32_t> req_values;  // SELECT_OPTION 선택지 값
  // 응답이 받아들여졌을 때: 고른 카드·선택지를 기록에 잇는다
  auto note_answer = [&](const uint32_t* a, size_t n) {
    if (!tags || !req_desc) return;
    TagState::Pick pk;
    pk.desc = req_desc;
    if (req_type == WX_REQ_SELECT_CARDS && req_hint < 32) {
      pk.key = std::to_string(req_desc) + "." + std::to_string(req_hint) + "." + std::to_string(req_nth);
      pk.handles.assign(a, a + n);
      tag_state.recent.push_back(std::move(pk));
    } else if (req_type == WX_REQ_SELECT_OPTION) {
      pk.option = true;
      for (size_t i = 0; i < n; ++i)  // 응답은 선택지 값 그대로
        if (std::find(req_values.begin(), req_values.end(), a[i]) != req_values.end()) {
          pk.key = std::to_string(req_desc) + "." + std::to_string(a[i]);
          tag_state.recent.push_back(pk);
        }
    }
    if (tag_state.recent.size() > 16) tag_state.recent.erase(tag_state.recent.begin(), tag_state.recent.end() - 16);
  };
  std::vector<uint32_t> picks(4096);
  wxframe::FieldModel mirror[2];  // UPDATE를 만들 껍데기 쪽 장 모델(온라인 방장과 같은 길)
  // 방어 위기 집계(Summary::Defense): 자리마다 이번 턴 사용 수, 「사용이 남았는데 끝」을 고른 턴
  // 비교(--*-ab, executor AB)면 비교하는 자리(ai_seat)만 센다
  const bool ab_mode = exec == Exec::AB || g_guard_ab || !g_weights_ab.empty() || !g_card_values_ab.empty() ||
                       !g_action_model_ab.empty() || !g_policy_ab.empty();
  int used_turn[2] = {};
  uint32_t free_end_turn[2] = {~0u, ~0u};
  auto note_defense = [&](uint8_t p, uint32_t chosen) {
    const wxframe::FieldModel& f = mirror[p];
    if (f.game().turn_player == p || !(f.game().phase & WX_PHASE_ATTACK)) return;
    const size_t n = wxai_option_info(ai[p], 0, nullptr, nullptr);
    std::vector<uint8_t> kinds(n);
    for (size_t i = 0; i < n; ++i) wxai_option_info(ai[p], i, &kinds[i], nullptr);
    const bool end = chosen < n && kinds[chosen] == WX_ACT_END;
    if (chosen < n && kinds[chosen] == WX_ACT_USE) ++used_turn[p];
    int threat = 0, life = 0;
    for (const auto& z : f.zones()) {
      const auto& cs = f.zone(z.id);
      if (cs.empty()) continue;
      const wx_card_info* c = f.card(cs.back());
      const bool up = c && !(c->flags & 1);
      if (z.owner == p && z.name == "life_cloth") life = static_cast<int>(cs.size());
      if (z.owner != p && z.owner < 2 && up && z.name == "lrig_center") ++threat;
      if (z.owner != p && z.owner < 2 && up && z.front != 0xFFFF && f.zone(z.front).empty()) ++threat;
    }
    if (threat <= life) return;
    auto& d = sum.defense;
    ++d.crisis;
    if (!end) return;
    ++d.end;
    std::vector<wxai_token> toks(wxai_tokens(ai[p], nullptr, 0, nullptr, 0));
    wxai_tokens(ai[p], nullptr, 0, toks.data(), toks.size());
    bool any = false, open = false;
    size_t i = 0;
    for (const auto& t : toks) {
      if (t.type != WXAI_TOKEN_OPTION) continue;
      if (i < n && kinds[i] == WX_ACT_USE) {
        any = true;
        open = open || t.f[69] == 0;
      }
      ++i;
    }
    if (open) {
      ++d.free;
      free_end_turn[p] = turns;
    } else if (any) {
      ++d.blocked;
    } else {
      ++d.none;
    }
    if (used_turn[p] > 0) ++d.after_use;
  };
  for (int step = 0; step < kMaxSteps; ++step) {
    const int r = wx_process(duel);
    for (uint8_t v = 0; v < 4; ++v) {
      std::vector<uint8_t> buf(wx_get_messages(duel, v, nullptr, 0));
      if (buf.empty()) continue;
      wx_get_messages(duel, v, buf.data(), buf.size());
      if (v <= WX_VIEW_P2) {
        wxai_on_messages(ai[v], buf.data(), buf.size());
        if (judged[v])
          for (size_t pos = 0; pos + 6 <= buf.size(); pos += 4 + u32(buf.data() + pos))
            mirror[v].apply(buf.data() + pos, 4 + u32(buf.data() + pos));
      }
      if (v != WX_VIEW_ALL) continue;
      if (all_view) all_view->insert(all_view->end(), buf.begin(), buf.end());
      for (size_t pos = 0; pos + 6 <= buf.size();) {
        const uint8_t* m = buf.data() + pos;
        const uint32_t size = u32(m);
        const uint16_t type = static_cast<uint16_t>(m[4] | m[5] << 8);
        if (g_trace) {
          char line[512];
          wx_dump_message(m, 4 + size, line, sizeof line);
          std::printf("  %s\n", line);
          std::fflush(stdout);
        }
        if (type == WX_MSG_NEW_TURN) ++turns, turn_requests = 0, used_turn[0] = used_turn[1] = 0;
        if (type == WX_MSG_WIN) {
          won = true;
          winner = m[6];
        }
        if (type == WX_MSG_REQUEST) {
          has_req = true;
          req_type = m[6];
          req_player = m[7] & 1;
          req_hint = u32(m + 8);
          req_min = u32(m + 12);
          req_max = u32(m + 16);
          req_n = m[20] | m[21] << 8;
          // 선택지 뒤: cancelable u8, source u32, source_desc u32
          const size_t each = req_type == WX_REQ_SELECT_ACTION ? 15 : req_type == WX_REQ_SELECT_CARDS ? 4 : 12;
          const size_t tail = 22 + each * req_n;
          req_values.clear();
          if (req_type == WX_REQ_SELECT_OPTION)
            for (uint32_t i = 0; i < req_n && 22 + 12 * (i + 1) <= 4 + size; ++i) req_values.push_back(u32(m + 22 + 12 * i));
          req_desc = tail + 9 <= 4 + size ? u32(m + tail + 5) : 0;
          if (req_desc != run_desc[req_player]) {
            run_desc[req_player] = req_desc;
            run_n[req_player].clear();
          }
          req_nth = req_type == WX_REQ_SELECT_CARDS ? run_n[req_player][req_hint]++ : 0;
        }
        pos += 4 + size;
      }
    }
    if (!logs.empty()) {
      why = "코어 로그: " + logs.front();
      return false;
    }
    if (turns > kMaxTurns) {
      why = "끝나지 않음(" + std::to_string(kMaxTurns) + "턴 초과)";
      return false;
    }
    if (r == WX_END) {
      if (!won) {
        why = "WIN 없이 끝남";
        return false;
      }
      if (branch) {
        branch->ended = true;
        branch->winner = winner;
      }
      if (ai_vs_ai && exec != Exec::AB && !g_guard_ab && g_weights_ab.empty() && g_card_values_ab.empty() && g_action_model_ab.empty() && g_policy_ab.empty() && !seat_weights ? winner == 0 : winner == ai_seat) ++sum.ai_wins;
      sum.turns += turns;
      for (int p = 0; p < 2; ++p) {
        if (judged[p]) sum.rejections += wxai_rejections(ai[p]);
        if (winner != p && free_end_turn[p] == turns) ++sum.defense.lost;
      }
      return true;
    }
    if (r != WX_NEED_RESPONSE) continue;
    if (++turn_requests > kMaxTurnRequests) {
      why = "끝나지 않음(한 턴에 요청 " + std::to_string(kMaxTurnRequests) + "개 초과)";
      return false;
    }
    if (!has_req) {
      why = "NEED_RESPONSE인데 요청 메시지가 없음";
      return false;
    }
    const uint8_t p = req_player;
    if (judged[p]) {
      const std::vector<uint8_t> upd = mirror[p].make_update(duel, p);
      if (!upd.empty()) {
        mirror[p].apply(upd.data(), upd.size());
        wxai_on_message(ai[p], upd.data(), upd.size());
      }
      if (on_decision) (*on_decision)(p, ai[p]);  // 판 특징 기록(밸류 학습)
    }
    // 갈라진 뒤 horizon 턴이 지나면(누구의 결정이든) 멈추고 갈라진 자리의 판 특징을 남긴다
    // to_end면 멈추지 않고 1..horizon 턴마다 남기며 판 끝까지 둔다(V 진단)
    if (branch && branch->applied) {
      auto snap = [&](std::vector<float>& x) {
        const int bs = branch->seat;
        const std::vector<uint8_t> upd = mirror[bs].make_update(duel, static_cast<uint8_t>(bs));
        if (!upd.empty()) {
          mirror[bs].apply(upd.data(), upd.size());
          wxai_on_message(ai[bs], upd.data(), upd.size());
        }
        x.resize(wxai_features(nullptr, nullptr, 0));
        wxai_features(ai[bs], x.data(), x.size());
      };
      if (branch->to_end) {
        while (static_cast<int>(branch->xs.size()) < branch->horizon && turns >= branch_turn + branch->xs.size() + 2) {
          branch->xs.emplace_back();
          snap(branch->xs.back());
        }
      } else if (turns >= branch_turn + branch->horizon + 1) {
        branch->stopped = true;
        snap(branch->x);
        return true;
      }
    }
    // 갈라 보기: 행동 선택, picks면 배우는 카드 고르기도 센다
    bool branch_point = branch && judged[p] && req_type == WX_REQ_SELECT_ACTION;
    if (branch && judged[p] && branch->picks && req_type == WX_REQ_SELECT_CARDS)
      for (size_t i = 0, n = wxai_option_info(ai[p], 0, nullptr, nullptr); i < n && !branch_point; ++i)
        branch_point = wxai_option_pick(ai[p], i, nullptr) != 0;
    const int dec_index = branch_point ? decisions++ : -1;
    if (branch_point && branch->points) {
      Branch::Point pt;
      pt.index = dec_index;
      pt.seat = p;
      pt.turn = static_cast<int>(turns);
      pt.type = req_type;
      pt.hint = req_hint;
      pt.x.resize(wxai_features(nullptr, nullptr, 0));
      wxai_features(ai[p], pt.x.data(), pt.x.size());
      const size_t n = wxai_option_info(ai[p], 0, nullptr, nullptr);
      for (size_t i = 0; i < n; ++i) {
        uint8_t k = 0;
        uint32_t c = 0;
        wxai_option_info(ai[p], i, &k, &c);
        uint32_t hd = 0;
        if (req_type == WX_REQ_SELECT_CARDS) k = wxai_option_pick(ai[p], i, &hd);
        pt.kinds.push_back(k);
        pt.cids.push_back(c);
        pt.handles.push_back(hd);
        if (req_type == WX_REQ_SELECT_CARDS) {
          const size_t nf = wxai_pick_features(nullptr, 0, nullptr, 0);
          pt.pf.resize(pt.pf.size() + nf);
          wxai_pick_features(ai[p], i, pt.pf.data() + pt.pf.size() - nf, nf);
        }
        const size_t no = wxai_option_features(nullptr, 0, nullptr, 0);
        pt.of.resize(pt.of.size() + no);
        wxai_option_features(ai[p], i, pt.of.data() + pt.of.size() - no, no);
      }
      branch->points->push_back(std::move(pt));
    }
    if (branch_point && dec_index == branch->at) {
      // AI에게도 답을 받아 둔다(내부 상태·PRNG가 기본 판과 같게), 응답만 바꾼다
      size_t n = 0;
      wxai_respond(ai[p], picks.data(), picks.size(), &n);
      wxai_take_action(ai[p], nullptr, nullptr);
      if (req_type == WX_REQ_SELECT_CARDS) {
        const int s = wx_set_response(duel, branch->pick_answer.data(), branch->pick_answer.size());
        if (s == WX_OK) note_answer(branch->pick_answer.data(), branch->pick_answer.size());
        branch->applied = true;
        branch->seat = p;
        branch_turn = turns;
        if (s != WX_OK) {
          branch->rejected = true;
          why = "갈라 본 선택이 거부됨";
          return false;
        }
        has_req = false;
        continue;
      }
      const uint32_t alt = branch->pick;
      {
        uint8_t k = 0;
        uint32_t c = 0;
        wxai_option_info(ai[p], alt, &k, &c);
        wxai_override_action(ai[p], k, c);  // 이 턴의 직전 행동도 갈라 본 것으로
      }
      const int s = wx_set_response(duel, &alt, 1);
      branch->applied = true;
      branch->seat = p;
      branch_turn = turns;
      if (s != WX_OK) {
        branch->rejected = true;
        why = "갈라 본 선택이 거부됨";
        return false;
      }
      has_req = false;
      continue;
    }
    double ms = 0;
    bool done = false;
    for (int a = 0; a < kMaxAnswers && !done; ++a) {
      size_t n = 0;
      const auto t0 = std::chrono::steady_clock::now();
      const int res = wxai_respond(ai[p], picks.data(), picks.size(), &n);
      ms += std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
      if (res == WXAI_ANSWER) {
        if (branch_point && branch->points && n > 0) {
          branch->points->back().chosen = picks[0];
          if (req_type == WX_REQ_SELECT_CARDS) branch->points->back().answer.assign(picks.begin(), picks.begin() + n);
        }
        if (g_trace) {
          std::printf("  -> answer");
          for (size_t i = 0; i < n; ++i) std::printf(" %u", picks[i]);
          std::printf("\n");
          std::fflush(stdout);
        }
        const int s = wx_set_response(duel, picks.data(), n);
        if (s == WX_OK) {
          done = true;
          note_answer(picks.data(), n);
          if (on_answer && judged[p]) (*on_answer)(p, ai[p]);
          if (judged[p] && (!ab_mode || p == ai_seat) && req_type == WX_REQ_SELECT_ACTION && n > 0) note_defense(p, picks[0]);
        }
        else if (s != WX_ERR_INVALID) {
          why = "wx_set_response 오류 " + std::to_string(s);
          return false;
        }
      } else if (res == WXAI_CANCEL) {
        done = wx_cancel(duel) == WX_OK;
      } else {
        break;
      }
    }
    if (!done) {
      why = "AI가 답하지 못한 요청(플레이어 " + std::to_string(p) + ", hint " + std::to_string(req_hint) + ", 후보 " +
            std::to_string(req_n) + ", " + std::to_string(req_min) + ".." + std::to_string(req_max) + ")";
      return false;
    }
    if (*wxai_error(ai[p])) {
      why = std::string("executor: ") + wxai_error(ai[p]);
      return false;
    }
    if (judged[p]) {
      ++sum.requests;
      sum.total_ms += ms;
      sum.max_ms = std::max(sum.max_ms, ms);
    }
    has_req = false;
  }
  why = "진행 단계 한도 초과(무한 루프?)";
  return false;
}

std::vector<std::string> deck_pool(const std::string& prefix, bool built_only, int* skipped) {
  std::vector<std::string> pool;
  for (const auto& f : std::filesystem::directory_iterator(wxtest::data_dir() + "/decks")) {
    if (f.path().extension() != ".json") continue;
    if (!prefix.empty() && f.path().stem().string().rfind(prefix, 0) != 0) continue;
    wxtest::DeckFile d;
    std::string why;
    if (load(f.path().stem().string(), d, why)) {
      if (!built_only || d.name.find("시험") == std::string::npos) pool.push_back(f.path().stem().string());
    } else if (skipped) {
      ++*skipped;
    }
  }
  std::sort(pool.begin(), pool.end());  // 디렉터리 순서와 상관없이 같은 판
  return pool;
}

std::vector<std::string> deck_list(const std::string& path, int* skipped) {
  std::vector<std::string> pool;
  std::ifstream f(path, std::ios::binary);
  for (std::string name; std::getline(f, name);) {
    if (!name.empty() && name.back() == '\r') name.pop_back();
    if (name.empty()) continue;
    wxtest::DeckFile d;
    std::string why;
    if (load(name, d, why)) pool.push_back(name);
    else if (skipped) ++*skipped;
  }
  std::sort(pool.begin(), pool.end());
  pool.erase(std::unique(pool.begin(), pool.end()), pool.end());
  return pool;
}

bool set_policy(const std::string& both, const std::string& ab, float temp, std::string& why) {
  g_policy.clear();
  g_policy_ab.clear();
  g_policy_temp = temp;
  for (auto [path, out] : {std::pair{&both, &g_policy}, std::pair{&ab, &g_policy_ab}}) {
    if (path->empty()) continue;
    std::ifstream f(*path, std::ios::binary);
    out->assign(std::istreambuf_iterator<char>(f), {});
    if (out->empty()) {
      why = "신경망 파일(" + *path + ")을 읽지 못함";
      return false;
    }
  }
  return true;
}

Summary run(const Options& opt) {
  g_trace = opt.trace;
  if (std::string why; !set_policy(opt.policy, opt.policy_ab, opt.policy_temp, why)) {
    std::printf("FAIL ai: %s\n", why.c_str());
    Summary bad;
    bad.failed = bad.games = opt.games;
    return bad;
  }
  g_weights_path = opt.weights;
  g_guard_ab = opt.guard_ab;
  g_weights_ab.clear();
  if (!opt.weights_ab.empty()) {
    std::ifstream f(opt.weights_ab, std::ios::binary);
    g_weights_ab.assign(std::istreambuf_iterator<char>(f), {});
  }
  g_card_values_ab.clear();
  if (!opt.card_values_ab.empty()) {
    std::ifstream f(opt.card_values_ab, std::ios::binary);
    g_card_values_ab.assign(std::istreambuf_iterator<char>(f), {});
  }
  g_action_model_ab.clear();
  if (!opt.action_model_ab.empty()) {
    std::ifstream f(opt.action_model_ab, std::ios::binary);
    g_action_model_ab.assign(std::istreambuf_iterator<char>(f), {});
    if (g_action_model_ab.empty()) {
      std::printf("FAIL ai: --action-model-ab 파일(%s)을 읽지 못함\n", opt.action_model_ab.c_str());
      Summary bad;
      bad.failed = bad.games = opt.games;
      return bad;
    }
  }
  Summary sum;
  std::vector<std::string> pool;
  if (opt.deck.empty()) {
    pool = deck_pool(opt.pool, opt.built_only, &sum.skipped_decks);
    if (pool.empty()) {
      std::printf("FAIL ai: 덱 풀이 비었음\n");
      sum.failed = sum.games = opt.games;
      return sum;
    }
  }
  auto decks_of = [&](uint64_t seed, std::string& d0, std::string& d1) {
    d0 = opt.deck, d1 = opt.deck2.empty() ? opt.deck : opt.deck2;
    if (opt.deck.empty()) {
      const uint64_t h = mix(seed);
      d0 = pool[h % pool.size()];
      d1 = pool[(h >> 32) % pool.size()];
    }
  };
  // ai_wins를 세는 자리: AI 대 랜덤·비교(--*-ab, executor AB)는 AI 자리, 그냥 AI 대 AI는 0번 자리
  const bool ab = opt.exec == Exec::AB || g_guard_ab || !g_weights_ab.empty() || !g_card_values_ab.empty() || !g_action_model_ab.empty() ||
                  !g_policy_ab.empty();
  auto counted_seat = [&](int ai_seat) { return opt.ai_vs_ai && !ab ? 0 : ai_seat; };
  if (!opt.verbose && !opt.trace && wxpar::threads() > 1) {
    // --threads: 판마다 따로 두고 판 번호 순서대로 합친다(스레드 수와 상관없이 같은 결과)
    struct Res {
      Summary s;
      bool ok = false;
      std::string why;
    };
    const int batch = wxpar::threads() * 4;
    for (int b = 0; b < opt.games; b += batch) {
      const int k = std::min(batch, opt.games - b);
      std::vector<Res> res(static_cast<size_t>(k));
      wxpar::run(k, [&](int j) {
        const int i = b + j;
        const uint64_t seed = opt.seed + static_cast<uint64_t>(i);
        std::string d0, d1;
        decks_of(seed, d0, d1);
        res[j].ok = play(seed, d0, d1, opt.ai_vs_ai, i % 2, res[j].why, res[j].s, nullptr, opt.exec);
      });
      for (int j = 0; j < k; ++j) {
        const Summary& s = res[j].s;
        ++sum.games;
        sum.ai_wins += s.ai_wins;
        sum.turns += s.turns;
        sum.requests += s.requests;
        sum.rejections += s.rejections;
        for (auto [to, from] : {std::pair{&sum.defense.crisis, s.defense.crisis}, {&sum.defense.end, s.defense.end},
                                {&sum.defense.free, s.defense.free}, {&sum.defense.blocked, s.defense.blocked},
                                {&sum.defense.none, s.defense.none}, {&sum.defense.after_use, s.defense.after_use},
                                {&sum.defense.lost, s.defense.lost}})
          *to += from;
        sum.total_ms += s.total_ms;
        sum.max_ms = std::max(sum.max_ms, s.max_ms);
        if (res[j].ok) {
          const uint64_t seed = opt.seed + static_cast<uint64_t>(b + j);
          std::string d0, d1;
          decks_of(seed, d0, d1);
          auto& e = sum.by_deck[counted_seat((b + j) % 2) == 0 ? d0 : d1];
          ++e.first;
          e.second += s.ai_wins;
        }
        if (!res[j].ok) {
          ++sum.failed;
          const uint64_t seed = opt.seed + static_cast<uint64_t>(b + j);
          std::string d0, d1;
          decks_of(seed, d0, d1);
          std::printf("FAIL ai seed %llu (%s vs %s): %s\n", static_cast<unsigned long long>(seed), d0.c_str(), d1.c_str(),
                      res[j].why.c_str());
        }
      }
    }
    return sum;
  }
  for (int i = 0; i < opt.games; ++i) {
    const uint64_t seed = opt.seed + static_cast<uint64_t>(i);
    std::string d0, d1;
    decks_of(seed, d0, d1);
    const int ai_seat = i % 2;
    if (opt.verbose) {
      std::printf("seed %llu %s vs %s ...\n", static_cast<unsigned long long>(seed), d0.c_str(), d1.c_str());
      std::fflush(stdout);
    }
    std::string why;
    ++sum.games;
    const int wins_before = sum.ai_wins;
    const uint64_t turns_before = sum.turns;
    const bool ok = play(seed, d0, d1, opt.ai_vs_ai, ai_seat, why, sum, nullptr, opt.exec);
    if (ok) {
      auto& e = sum.by_deck[counted_seat(ai_seat) == 0 ? d0 : d1];
      ++e.first;
      e.second += sum.ai_wins - wins_before;
    }
    if (ok && opt.verbose)
      std::printf("  -> %s (AI 자리 %d, %llu턴)\n", sum.ai_wins > wins_before ? "AI 승" : "AI 패", ai_seat,
                  static_cast<unsigned long long>(sum.turns - turns_before));
    if (!ok) {
      ++sum.failed;
      std::printf("FAIL ai seed %llu (%s vs %s): %s\n", static_cast<unsigned long long>(seed), d0.c_str(), d1.c_str(),
                  why.c_str());
    }
  }
  return sum;
}

int arts_report(const std::string& path) {
  auto& db = wxfuzz::real_db();
  std::map<uint32_t, std::vector<std::string>> arts;  // cid → 든 덱
  for (const auto& f : std::filesystem::directory_iterator(wxtest::data_dir() + "/decks")) {
    if (f.path().extension() != ".json") continue;
    wxtest::DeckFile d;
    std::string why;
    if (!load(f.path().stem().string(), d, why) || d.name.find("시험") != std::string::npos) continue;
    for (uint32_t cid : d.lrig) {
      wx_card_data c{};
      if (wxfuzz::read_real_card(nullptr, cid, &c) && (c.type & (1u << 2))) {
        auto& decks = arts[cid];
        if (decks.empty() || decks.back() != f.path().stem().string()) decks.push_back(f.path().stem().string());
      }
    }
  }
  wxai_options o{};
  o.card_reader = wxfuzz::read_real_card;
  o.props_reader = read_props;
  wxai* ai = wxai_create(&o);
  std::ofstream out(path, std::ios::binary);
  out << "# 아츠 효과 프로필(AI가 읽은 것)\n\n"
      << "`wx_runner --arts-report`로 만든다. 구축덱(시험 덱 제외)에 든 아츠 " << arts.size() << "장.\n"
      << "비움 = 면을 비운다(바니시·패·트래시·에나·덱), 다운·동결·어택금지 = 면은 남는다, 파워-N = 그 파워 이하면 비움. "
      << "[모드] = 킬각 계획에서 뺀다, [가변] = 조건부로 바뀌는 부분은 안 믿는다(기본 면 수만).\n\n"
      << "| cid | 이름 | AI 해석 | 원문 | 덱 |\n| --- | --- | --- | --- | --- |\n";
  for (const auto& [cid, decks] : arts) {
    char desc[256];
    wxai_debug_arts(ai, cid, desc, sizeof desc);
    std::string text = db.text_of(cid).ability;  // 표시용(판정은 card_props)
    for (char& ch : text)
      if (ch == '\n') ch = ' ';
    std::string where;
    for (size_t k = 0; k < decks.size() && k < 3; ++k) where += (k ? ", " : "") + decks[k];
    if (decks.size() > 3) where += " 외 " + std::to_string(decks.size() - 3);
    out << "| " << cid << " | " << db.name_of(cid) << " | " << desc << " | " << text << " | " << where << " |\n";
  }
  wxai_destroy(ai);
  return static_cast<int>(arts.size());
}

}  // namespace wxaimatch
