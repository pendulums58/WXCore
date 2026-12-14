// 점수 함수 v0(손으로 정한 규칙과 점수). 판 복제가 없으므로 행동 뒤의 판은 보지 않고,
// 행동 자체와 지금 판(뷰 메시지 + UPDATE)으로만 고른다(설계 3-1)
#include "ai_brain.h"
#include "ai_tags.h"

#include <algorithm>
#include <bit>
#include <cmath>
#include <cstdlib>
#include <cstring>

namespace wxai_impl {

namespace {

constexpr uint32_t kLrig = 1u << 0, kSigni = 1u << 1, kArts = 1u << 2, kSpell = 1u << 3, kAssist = 1u << 4, kPiece = 1u << 6, kKey = 1u << 7;
constexpr uint8_t kAnyColor = 0x3F;
constexpr uint16_t kNoZone = 0xFFFF;

uint8_t color_of_letter(char ch) {
  switch (ch) {
    case 'W': return 1;
    case 'R': return 2;
    case 'U': return 4;
    case 'G': return 8;
    case 'B': return 16;
    default: return kAnyColor;  // C
  }
}

// "{W}{W/R}{C}" → 기호마다 색 비트
std::vector<uint8_t> parse_cost(const char* s) {
  std::vector<uint8_t> out;
  if (!s) return out;
  uint8_t cur = 0;
  bool in = false;
  for (const char* p = s; *p; ++p) {
    if (*p == '{') {
      in = true;
      cur = 0;
    } else if (*p == '}') {
      if (in) out.push_back(cur ? cur : kAnyColor);
      in = false;
    } else if (in && *p != '/') {
      const uint8_t c = color_of_letter(*p);
      cur = c == kAnyColor ? kAnyColor : static_cast<uint8_t>(cur | c);
    }
  }
  return out;
}

// 제약 종류(설계 3-5). 카드 속성(card_props, 빌드 때 일본어 텍스트로 계산)의 비트
enum Restrict : uint32_t {
  kTrashLock = 1u << 0,  // 상대 트래시의 카드가 능력을 잃는 등
  kLimitDown = 1u << 1,  // 상대 리미트 감소
  kNoEffect = 1u << 2,   // 상대 효과를 받지 않음
  kNoAttack = 1u << 3,   // 상대가 어택할 수 없음
  kNoGrow = 1u << 4,     // 상대가 그로우할 수 없음
};
constexpr int kRestrictKinds = 5;

}  // namespace

void Brain::setup(uint8_t me, wx_card_reader reader, PropsReader props_fn, void* user, const std::vector<uint32_t>& deck,
                  const char* weights_json) {
  me_ = me;
  reader_ = reader;
  props_reader_ = props_fn;
  user_ = user;
  w_.load(weights_json);
  if (!reader_) return;
  // 색 수요: 덱의 사용·그로우 코스트 기호. 여러 색 기호는 나눠서, 《無》는 세지 않는다
  double total = 0;
  for (uint32_t cid : deck)
    for (uint8_t s : card_static(cid).cost) {
      if (s == kAnyColor) continue;
      const int k = std::popcount(s);
      for (int b = 0; b < 5; ++b)
        if (s & (1 << b)) demand_[b] += 1.0 / k;
      total += 1;
    }
  if (total > 0)
    for (double& d : demand_) d /= total;
  // 제약 관련도: 그 제약이 내 덱에 얼마나 걸리는가(카드 수 비율)
  if (!props_reader_ || deck.empty()) return;
  double trash = 0, removal = 0, high = 0, signi = 0;
  for (uint32_t cid : deck) {
    const uint32_t f = props(cid).flags;
    if (f & kPropOwnTrash) trash += 1;
    if (f & kPropOppSigni) removal += 1;
    const CardStatic& s = card_static(cid);
    if (s.type & kSigni) {
      signi += 1;
      if (s.level >= 3) high += 1;
    }
  }
  const double n = static_cast<double>(deck.size());
  relevance_[0] = std::min(1.0, trash / n * 2);  // 트래시를 쓰는 카드가 덱의 절반이면 1
  relevance_[1] = signi > 0 ? high / signi : 0;
  relevance_[2] = std::min(1.0, removal / n * 2);
  relevance_[3] = 1;
  relevance_[4] = 1;
}

const CardProps& Brain::props(uint32_t cid) {
  auto it = props_.find(cid);
  if (it != props_.end()) return it->second;
  CardProps p;
  if (const wxai_card_props* r = cid && props_reader_ ? props_reader_(user_, cid) : nullptr) {
    p.flags = r->flags;
    p.down_cost = r->down_cost;
    p.key_leave = r->key_leave;
    for (int i = 0; i < 32; ++i) p.mode_score[i] = r->mode_score[i];
    p.arts = decode_arts(r->arts ? r->arts : "");
  }
  return props_[cid] = p;
}

bool Brain::line_has(uint32_t cid, uint32_t desc, uint16_t CardProps::*mask) {
  if (desc / 32 != cid || desc % 32 < 16 || desc % 32 >= 31) return false;
  return (props(cid).*mask >> (desc % 32 - 16)) & 1;
}

bool Brain::down_user(uint32_t cid) { return props(cid).flags & kPropDownIgnition; }

bool Brain::front_open(uint16_t zone) {
  const uint16_t front = zone < f_->zones().size() ? f_->zones()[zone].front : kNoZone;
  return front == kNoZone || f_->zone(front).empty();
}

bool Brain::pointless(const Option& o) {
  if (!guard_ || o.kind != WX_ACT_USE || !o.handle) return false;
  const wx_card_info* c = f_->card(o.handle);
  if (!c || !(card_static(c->cid).type & (kArts | kSpell | kPiece))) return false;
  const ArtsProfile& p = profile(c->cid);
  if (p.needs_targets) {
    bool any = false;
    for (const auto& z : f_->zones())
      if (z.front != kNoZone && z.owner == 1 - me_ && !f_->zone(z.id).empty()) any = true;
    if (!any) return true;
  }
  if (p.grow_skip_level) {
    const auto l = cards_in(me_, "lrig_center");
    if (l.empty() || static_cast<int>(l.back()->level) != p.grow_skip_level) return true;
  }
  return false;
}

void Brain::guard_mask(const wxframe::FieldModel& f, const Request& r, std::vector<uint8_t>& blocked) {
  if (!reader_ || r.type != WX_REQ_SELECT_ACTION) return;
  f_ = &f;
  for (size_t i = 0; i < r.options.size() && i < blocked.size(); ++i)
    if (pointless(r.options[i])) blocked[i] = 1;
}

size_t Brain::better_zone(const wxframe::FieldModel& f, const Request& r, size_t i) {
  if (!guard_ || !reader_ || r.type != WX_REQ_SELECT_ACTION || i >= r.options.size()) return i;
  f_ = &f;
  const Option& o = r.options[i];
  // 빈 칸에 낼 때만(겹쳐 내기·라이즈는 신경망이 고른 그대로)
  if (o.kind != WX_ACT_PLAY_SIGNI || !f.zone(o.zone).empty()) return i;
  const wx_card_info* c = f.card(o.handle);
  if (!c) return i;
  const int power = card_static(c->cid).power;
  size_t best = i;
  double best_sc = place_score(o.zone, power, c->cid);
  for (size_t j = 0; j < r.options.size(); ++j) {
    const Option& x = r.options[j];
    if (j == i || x.kind != WX_ACT_PLAY_SIGNI || x.handle != o.handle || !f.zone(x.zone).empty()) continue;
    const double sc = place_score(x.zone, power, c->cid);
    if (sc > best_sc + 1e-9) {
      best_sc = sc;
      best = j;
    }
  }
  return best;
}

double Brain::place_score(uint16_t zone, int power, uint32_t cid) {
  // 정면이 비면 다음 턴 어택이 대미지, 정면이 나보다 약하면 바니시, 세면 막기만 한다(라이프가 적을수록 막는 값이 크다)
  const uint16_t front = zone < f_->zones().size() ? f_->zones()[zone].front : kNoZone;
  const auto& in_front = front == kNoZone ? std::vector<uint32_t>{} : f_->zone(front);
  const wx_card_info* d = in_front.empty() ? nullptr : f_->card(in_front.back());
  // 다운이 코스트인 【起】로 일하는 시그니(ミヤコケシ 등)는 정면이 빈 칸을 어택할 시그니에게 양보한다(사용자 관전)
  if (!d && down_user(cid)) return w_["place_open_front"] - w_["place_down_user_open"];
  if (!d) return w_["place_open_front"];
  if (power >= d->power) return w_["place_beats_front"];
  return w_["place_block"] + w_["place_block_low_life"] / (life(me_) + 1);
}

uint32_t Brain::restrictions(uint32_t cid) { return (props(cid).flags & kPropRestrictMask) >> kPropRestrictShift; }

double Brain::demand(uint8_t color) const {
  double d = 0;
  for (int b = 0; b < 5; ++b)
    if (color & (1 << b)) d += demand_[b];
  return d;
}

int Brain::center_limit() {
  int limit = 0;
  for (const auto* c : cards_in(me_, "lrig_center")) limit = std::max(limit, static_cast<int>(c->limit));
  return limit;
}

const ArtsProfile& Brain::profile(uint32_t cid) { return props(cid).arts; }

const char* Brain::feature_name(size_t i) {
  static const char* kNames[kFeatures] = {
      "my_life",    "opp_life",    "life_diff",  "my_level",     "opp_level",   "my_signi",  "opp_signi",
      "my_power",   "opp_power",   "my_hand",    "opp_hand",     "my_ena",      "opp_ena",   "my_deck",
      "opp_deck",   "my_arts",     "opp_lrig_deck", "my_keys",   "opp_keys",    "my_coins",  "opp_coins",
      "turn",       "my_turn",     "my_open_lanes", "opp_open_lanes", "my_guards"};
  return i < kFeatures ? kNames[i] : "";
}

void Brain::features(const wxframe::FieldModel& f, float* out) {
  f_ = &f;
  const uint8_t opp = 1 - me_;
  auto count = [&](uint8_t p, const char* z) { return static_cast<float>(cards_in(p, z).size()); };
  auto level = [&](uint8_t p) {
    const auto l = cards_in(p, "lrig_center");
    return l.empty() ? 0.0f : static_cast<float>(l.back()->level);
  };
  float signi[2] = {}, power[2] = {}, open[2] = {};
  for (const auto& z : f.zones()) {
    if (z.front == kNoZone || z.owner > 1) continue;  // 시그니 존만 정면이 있다
    const auto& cs = f.zone(z.id);
    if (cs.empty()) continue;
    const wx_card_info* c = f.card(cs.back());
    if (!c) continue;
    signi[z.owner] += 1;
    power[z.owner] += static_cast<float>(c->power);
    if (f.zone(z.front).empty()) open[z.owner] += 1;  // 정면이 비었다: 어택이 대미지
  }
  float guards = 0;
  for (const auto* c : cards_in(me_, "hand"))
    if (card_static(c->cid).guard) guards += 1;
  const float v[kFeatures] = {count(me_, "life_cloth") / 7,
                              count(opp, "life_cloth") / 7,
                              (count(me_, "life_cloth") - count(opp, "life_cloth")) / 7,
                              level(me_) / 5,
                              level(opp) / 5,
                              signi[me_] / 3,
                              signi[opp] / 3,
                              power[me_] / 30000,
                              power[opp] / 30000,
                              count(me_, "hand") / 10,
                              count(opp, "hand") / 10,
                              count(me_, "ena") / 10,
                              count(opp, "ena") / 10,
                              count(me_, "main_deck") / 40,
                              count(opp, "main_deck") / 40,
                              static_cast<float>(arts_left()) / 5,
                              count(opp, "lrig_deck") / 10,
                              count(me_, "key"),
                              count(opp, "key"),
                              static_cast<float>(f.player(me_).coins) / 5,
                              static_cast<float>(f.player(opp).coins) / 5,
                              static_cast<float>(f.game().turn_count) / 20,
                              f.game().turn_player == me_ ? 1.0f : 0.0f,
                              open[me_] / 3,
                              open[opp] / 3,
                              guards / 4};
  std::copy(v, v + kFeatures, out);
}

namespace {
uint64_t cv_key(uint32_t cid, uint32_t kind, uint32_t sit) { return static_cast<uint64_t>(cid) << 16 | kind << 8 | sit; }
}  // namespace

void Brain::set_card_values(const std::string& json) {
  // 칸마다 [횟수, V 상승 합]. 같은 (종류, 상황)의 평균을 빼서 「그 종류의 보통 행동보다 얼마나 나은가」로 바꾸고, 횟수가 적으면 0 쪽으로
  double shrink = 30;
  if (size_t k = json.find("\"shrink\""); k != std::string::npos) shrink = std::strtod(json.c_str() + json.find(':', k) + 1, nullptr);
  struct Cell {
    uint32_t cid, kind, sit;
    double n, sum;
  };
  std::vector<Cell> cells;
  std::vector<std::pair<std::pair<uint64_t, uint64_t>, std::pair<double, double>>> combo_cells;
  size_t pos = json.find("\"cells\"");  // cells는 파일 끝에 둔다(뒤의 다른 키를 칸으로 읽지 않게)
  if (pos != std::string::npos) pos += 6;
  while (pos != std::string::npos) {
    const size_t q = json.find('"', pos + 1);
    if (q == std::string::npos) break;
    const size_t q2 = json.find('"', q + 1);
    const size_t br = json.find('[', q2);
    if (q2 == std::string::npos || br == std::string::npos) break;
    const std::string key = json.substr(q + 1, q2 - q - 1);
    char* end = nullptr;
    if (!key.empty() && key[0] == 'x') {  // 연계 칸
      uint64_t v[4] = {};
      const char* k = key.c_str() + 1;
      for (auto& x : v) {
        x = std::strtoull(k, &end, 10);
        k = *end == '.' ? end + 1 : end;
      }
      const double n = std::strtod(json.c_str() + br + 1, &end);
      const double sum = std::strtod(end + 1, &end);
      if (n > 0) combo_cells.push_back({{v[0] << 8 | v[1], v[2] << 8 | v[3]}, {n, sum}});
      pos = json.find(']', br);
      continue;
    }
    Cell c{};
    c.cid = static_cast<uint32_t>(std::strtoul(key.c_str(), &end, 10));
    if (*end == '.') c.kind = static_cast<uint32_t>(std::strtoul(end + 1, &end, 10));
    if (*end == '.') c.sit = static_cast<uint32_t>(std::strtoul(end + 1, &end, 10));
    c.n = std::strtod(json.c_str() + br + 1, &end);
    c.sum = std::strtod(end + 1, &end);
    if (c.cid && c.n > 0) cells.push_back(c);
    pos = json.find(']', br);
  }
  std::map<uint32_t, std::pair<double, double>> base;  // (종류, 상황) → (횟수, 합)
  for (const Cell& c : cells) {
    auto& b = base[c.kind << 8 | c.sit];
    b.first += c.n;
    b.second += c.sum;
  }
  // 끝내기 기준 표(A5j, "baseline": "end"): 칸 값이 이미 「끝내기(안 하기)보다 얼마나 나은가」라 평균을 빼지 않는다
  const bool end_baseline = json.find("\"baseline\": \"end\"") != std::string::npos;
  card_values_.clear();
  for (const Cell& c : cells) {
    const auto& b = base[c.kind << 8 | c.sit];
    const double mean = end_baseline ? 0 : b.second / b.first;
    card_values_[cv_key(c.cid, c.kind, c.sit)] = (c.sum - c.n * mean) / (c.n + shrink);
  }
  combos_.clear();
  for (const auto& [k, v] : combo_cells) combos_[k] = v.second / (v.first + shrink);  // 지점마다 이미 가운데로 맞춘 값
  // 고르기 모델(A5k, cells보다 앞): "pick_model": {"global": [w...], "kinds": {"종류": [w...], ...}}
  pick_global_.clear();
  pick_kinds_.clear();
  const size_t pm = json.find("\"pick_model\"");
  const size_t pm_end = json.find("\"cells\"");
  if (pm == std::string::npos || (pm_end != std::string::npos && pm > pm_end)) return;
  auto read_vec = [&](size_t br, std::vector<double>& v) {
    const char* p = json.c_str() + br + 1;
    char* end = nullptr;
    for (size_t j = 0; j < kPickFeatures; ++j) {
      v.push_back(std::strtod(p, &end));
      if (end == p) break;
      p = end;
      while (*p == ',' || *p == ' ' || *p == '\n') ++p;
    }
    if (v.size() != kPickFeatures) v.clear();
  };
  const size_t g = json.find("\"global\"", pm);
  if (g == std::string::npos) return;
  read_vec(json.find('[', g), pick_global_);
  size_t k = json.find("\"kinds\"", pm);
  if (k == std::string::npos) return;
  const size_t close = json.find('}', k);
  for (size_t q = json.find('"', json.find('{', k)); q != std::string::npos && q < close; q = json.find('"', json.find(']', q))) {
    const uint32_t kind = static_cast<uint32_t>(std::strtoul(json.c_str() + q + 1, nullptr, 10));
    std::vector<double> v;
    read_vec(json.find('[', q), v);
    if (kind && kind < 256 && !v.empty()) pick_kinds_[static_cast<uint8_t>(kind)] = std::move(v);
  }
}

double Brain::combo_value(uint32_t cid, uint8_t kind) {
  if (combos_.empty() || !prev_.set) return 0;
  const auto it = combos_.find({static_cast<uint64_t>(prev_.cid) << 8 | prev_.kind, static_cast<uint64_t>(cid) << 8 | kind});
  return it == combos_.end() ? 0 : it->second;
}

void Brain::note_pick() {
  prev_before_ = prev_;
  if (pick_.kind != WX_ACT_END && pick_.cid) prev_ = pick_;
}

void Brain::override_pick(uint8_t kind, uint32_t cid) {
  prev_ = prev_before_;
  if (kind != WX_ACT_END && cid) prev_ = {true, kind, cid};
}

namespace {
constexpr int kMaxTriggerYes = 8;
}  // namespace

uint8_t Brain::pick_kind(const wxframe::FieldModel& f, const Request& r, size_t i) const {
  const uint8_t k = pick_hint_kind(f, r, i);
  if (!k || action_tags_.empty() || !r.source_desc) return k;
  const auto it = action_tags_.find(static_cast<uint64_t>(r.source_desc) << 24 | r.hint << 16 | std::min<uint32_t>(r.nth, 0xFFFF));
  if (it == action_tags_.end()) return k;
  return static_cast<uint8_t>((k >= 96 ? 192 : 128) + it->second);
}

void Brain::set_action_tags(const std::string& json) {
  action_tags_.clear();
  size_t pos = json.find("\"picks\"");
  const size_t stop = json.find("\"options\"");
  if (pos == std::string::npos) return;
  pos = json.find('{', pos);
  // "desc.힌트.n": {"함수": 횟수, ...}
  while (pos != std::string::npos) {
    const size_t q = json.find('"', pos + 1);
    if (q == std::string::npos || (stop != std::string::npos && q > stop)) break;
    const size_t q2 = json.find('"', q + 1);
    const size_t open = json.find('{', q2);
    const size_t close = json.find('}', q2);
    if (q2 == std::string::npos || open == std::string::npos || close == std::string::npos || close < open) break;
    char* end = nullptr;
    const char* k = json.c_str() + q + 1;
    const uint64_t desc = std::strtoull(k, &end, 10);
    const uint64_t hint = *end == '.' ? std::strtoull(end + 1, &end, 10) : 0;
    const uint64_t nth = *end == '.' ? std::strtoull(end + 1, &end, 10) : 0;
    std::vector<std::string> funcs;
    std::vector<int> counts;
    for (size_t a = json.find('"', open); a != std::string::npos && a < close;) {
      const size_t b = json.find('"', a + 1);
      const size_t colon = json.find(':', b);
      funcs.push_back(json.substr(a + 1, b - a - 1));
      counts.push_back(std::atoi(json.c_str() + colon + 1));
      a = json.find('"', b + 1);
    }
    std::vector<const char*> fs;
    for (const auto& x : funcs) fs.push_back(x.c_str());
    if (const int t = pick_tag(fs.data(), counts.data(), fs.size()); t && desc && hint < 32)
      action_tags_[desc << 24 | hint << 16 | std::min<uint64_t>(nth, 0xFFFF)] = static_cast<uint8_t>(t);
    pos = close;
  }
}

uint8_t Brain::pick_hint_kind(const wxframe::FieldModel& f, const Request& r, size_t i) const {
  if (r.type != WX_REQ_SELECT_CARDS || i >= r.options.size()) return 0;
  switch (r.hint) {
    case WX_HINT_MULLIGAN:
    case WX_HINT_START_LRIG:
    case WX_HINT_CENTER_LRIG:
    case WX_HINT_GROW:
    case WX_HINT_PAY_ENA:
    case WX_HINT_ATTACK_SIGNI:
    case WX_HINT_ATTACK_LRIG:
    case WX_HINT_GUARD:
    case WX_HINT_TRIGGER_ORDER:
    case WX_HINT_ORDER:
      return 0;
    default:
      break;
  }
  if (r.hint >= 32) return 0;
  const wx_card_info* c = f.card(r.options[i].handle);
  if (!c || !c->cid) return 0;
  return static_cast<uint8_t>((c->controller == me_ ? 32 : 96) + r.hint);
}

double Brain::card_value(uint32_t cid, uint8_t kind, uint8_t fallback) {
  if (card_values_.empty()) return 0;
  const int sit = situation(f_->game().turn_count, f_->game().turn_player == me_);
  auto it = card_values_.find(cv_key(cid, kind, sit));
  if (it == card_values_.end() && fallback && fallback != kind) it = card_values_.find(cv_key(cid, fallback, sit));
  return it == card_values_.end() ? 0 : it->second;
}

const char* Brain::pick_feature_name(size_t i) {
  static const char* kNames[kPickFeatures] = {
      "card_value", "mine",       "signi",      "spell",      "lrig_deck",  "guard",       "life_burst",
      "lv_now",     "lv_next",    "lv_far",     "level",      "power",      "dup_hand",    "dup_field",
      "payable",    "cost",       "color_demand", "guard_low_life", "signi_room", "in_hand", "on_field",
      "in_trash",   "in_deck",    "in_ena",     "opp_threat", "opp_down",   "opp_open_front", "keep_value"};
  return i < kPickFeatures ? kNames[i] : "";
}

void Brain::pick_features(const wxframe::FieldModel& f, const Request& r, size_t i, float* out) {
  f_ = &f;
  std::fill(out, out + kPickFeatures, 0.0f);
  const uint8_t kind = pick_kind(f, r, i);
  const wx_card_info* c = kind ? f.card(r.options[i].handle) : nullptr;
  if (!c) return;
  card_features(f, c, card_value(c->cid, kind, pick_hint_kind(f, r, i)), out);
}

const char* Brain::option_feature_name(size_t i) {
  static const char* kNames[kOptionHead] = {"is_pick", "kind", "hint", "place", "ena_left", "repeat"};
  return i < kOptionHead ? kNames[i] : pick_feature_name(i - kOptionHead);
}

void Brain::option_features(const wxframe::FieldModel& f, const Request& r, size_t i, float* out) {
  f_ = &f;
  std::fill(out, out + kOptionFeatures, 0.0f);
  if (i >= r.options.size()) return;
  float* x = out;
  x[2] = static_cast<float>(r.hint);
  if (r.type == WX_REQ_SELECT_CARDS) {
    x[0] = 1;
    x[1] = pick_kind(f, r, i);
    pick_features(f, r, i, x + kOptionHead);
    return;
  }
  if (r.type != WX_REQ_SELECT_ACTION) return;
  // 행동 고르기: 행동 종류와 그 카드(없으면 카드 특징은 0)
  const Option& o = r.options[i];
  x[1] = o.kind;
  const wx_card_info* c = o.handle ? f.card(o.handle) : nullptr;
  if (!c || !c->cid) return;
  const CardStatic& s = card_static(c->cid);
  if (o.kind == WX_ACT_PLAY_SIGNI && f.zone(o.zone).empty()) x[3] = static_cast<float>(place_score(o.zone, s.power, c->cid)) / 10;
  x[4] = static_cast<float>(static_cast<int>(cards_in(me_, "ena").size()) - static_cast<int>(s.cost.size())) / 5;
  const ActKey key{o.kind, c->cid, o.kind == WX_ACT_PLAY_SIGNI ? o.zone : o.effect};
  if (auto u = used_.find(key); u != used_.end()) x[5] = static_cast<float>(std::min(u->second, 4)) / 4;
  card_features(f, c, card_value(table_cid(o, c->cid), o.kind), x + kOptionHead);
}

bool Brain::set_action_model(const std::string& json) {
  if (!model_.load(json)) return false;
  bool same = model_.dim() == kFeatures + kOptionFeatures && model_.board_dim() == kFeatures;
  for (size_t i = 0; same && i < model_.dim(); ++i)
    same = model_.names()[i] == (i < kFeatures ? feature_name(i) : option_feature_name(i - kFeatures));
  if (!same) model_ = TreeModel{};
  return same;
}

double Brain::model_value(const Request& r, size_t i) {
  option_features(*f_, r, i, model_x_.data() + kFeatures);
  return model_.predict(model_x_.data());
}

void Brain::card_features(const wxframe::FieldModel& f, const wx_card_info* c, double cv, float* out) {
  const CardStatic& s = card_static(c->cid);
  const bool mine = c->controller == me_;
  const std::string& zn = c->zone < f.zones().size() ? f.zones()[c->zone].name : std::string();
  const bool field = c->zone < f.zones().size() && f.zones()[c->zone].front != kNoZone;
  int center = 0;
  for (const auto* l : cards_in(me_, "lrig_center")) center = std::max(center, static_cast<int>(l->level));
  const bool signi = (s.type & kSigni) != 0;
  int dup_hand = 0, dup_field = 0, room = 0;
  for (const auto* h : cards_in(me_, "hand"))
    if (h->cid == c->cid && h->handle != c->handle) ++dup_hand;
  for (const auto& z : f.zones()) {
    if (z.owner != me_ || z.front == kNoZone) continue;
    const auto& cs = f.zone(z.id);
    if (cs.empty()) ++room;
    else if (const wx_card_info* o = f.card(cs.back()); o && o->cid == c->cid && o->handle != c->handle) ++dup_field;
  }
  const int ena = static_cast<int>(cards_in(me_, "ena").size());
  const int level = field ? c->level : s.level;
  const int power = field ? c->power : s.power;
  float* x = out;
  x[0] = static_cast<float>(cv * 10);  // 카드 점수표 값(V 단위 ×10)
  x[1] = mine ? 1.0f : 0.0f;
  x[2] = signi ? 1.0f : 0.0f;
  x[3] = (s.type & kSpell) ? 1.0f : 0.0f;
  x[4] = (s.type & (kLrig | kArts | kPiece | kKey)) ? 1.0f : 0.0f;
  x[5] = s.guard ? 1.0f : 0.0f;
  x[6] = s.life_burst ? 1.0f : 0.0f;
  if (mine && signi) {
    x[7] = level <= center ? 1.0f : 0.0f;
    x[8] = level == center + 1 ? 1.0f : 0.0f;
    x[9] = level > center + 1 ? 1.0f : 0.0f;
  }
  x[10] = static_cast<float>(level) / 5;
  x[11] = static_cast<float>(power) / 15000;
  x[12] = static_cast<float>(std::min(dup_hand, 2)) / 2;
  x[13] = static_cast<float>(std::min(dup_field, 2)) / 2;
  x[14] = !s.cost.empty() && static_cast<int>(s.cost.size()) <= ena ? 1.0f : 0.0f;
  x[15] = static_cast<float>(s.cost.size()) / 5;
  x[16] = static_cast<float>(demand(c->color));
  x[17] = s.guard && life(me_) <= 2 ? 1.0f : 0.0f;
  x[18] = signi ? static_cast<float>(room) / 3 : 0.0f;
  x[19] = zn == "hand" ? 1.0f : 0.0f;
  x[20] = field ? 1.0f : 0.0f;
  x[21] = zn == "trash" ? 1.0f : 0.0f;
  x[22] = zn == "main_deck" ? 1.0f : 0.0f;
  x[23] = zn == "ena" ? 1.0f : 0.0f;
  if (!mine) {
    x[24] = static_cast<float>(std::min(threat(c->handle), 40.0)) / 20;
    x[25] = field && (c->flags & 1) ? 1.0f : 0.0f;
    x[26] = field && front_open(c->zone) ? 1.0f : 0.0f;  // 정면(내 칸)이 비었다: 어택이 대미지
  } else {
    x[27] = static_cast<float>(std::clamp(hand_value(c->handle), -10.0, 20.0)) / 10;
  }
}

double Brain::pick_model_value(const Request& r, size_t i, uint8_t kind, uint8_t fallback) {
  if (pick_global_.size() != kPickFeatures) return 0;
  float x[kPickFeatures];
  pick_features(*f_, r, i, x);
  auto it = pick_kinds_.find(kind);
  if (it == pick_kinds_.end() && fallback) it = pick_kinds_.find(fallback);
  double v = 0;
  for (size_t j = 0; j < kPickFeatures; ++j) v += (pick_global_[j] + (it == pick_kinds_.end() ? 0.0 : it->second[j])) * x[j];
  return v;
}

int Brain::arts_left() {
  int n = 0;
  for (const auto* c : cards_in(me_, "lrig_deck"))
    if (card_static(c->cid).type & kArts) ++n;
  return n;
}

int Brain::ena_need() {
  int need = 0;
  int level = -1;
  for (const auto* c : cards_in(me_, "lrig_center")) level = std::max(level, c->level);
  for (const auto* c : cards_in(me_, "lrig_deck")) {
    const CardStatic& s = card_static(c->cid);
    if ((s.type & kArts) || ((s.type & kLrig) && s.level == level + 1)) need = std::max(need, static_cast<int>(s.cost.size()));
  }
  return need;
}

bool Brain::choose_mode(const Request& r, std::vector<uint32_t>& out) {
  // 이 턴에 킬각·위기로 고른 아츠의 모드: 상대 시그니를 비우거나 막는 모드부터(모드 점수는 카드 속성)
  if (!props_reader_ || plan_turn_ != turn_ || w_["mode_by_plan"] < 0.5) return false;
  std::vector<std::pair<double, uint32_t>> v;
  for (const auto& o : r.options) {
    const double sc = o.desc ? props(o.desc / 32).mode_score[o.desc % 32] : 0;
    v.emplace_back(sc, o.value);
  }
  std::stable_sort(v.begin(), v.end(), [](const auto& a, const auto& b) { return a.first > b.first; });
  if (v.empty() || v[0].first <= 0) return false;
  const uint32_t n = static_cast<uint32_t>(r.options.size());
  const uint32_t hi = std::min(r.max, n), lo = std::min(r.min, hi);
  for (uint32_t i = 0; i < hi && i < v.size(); ++i)
    if (i < lo || v[i].first > 0) out.push_back(v[i].second);
  return out.size() >= lo;
}

int Brain::faces_needed(std::vector<uint32_t>& blockers) {
  blockers.clear();
  const uint8_t opp = 1 - me_;
  // 내 어택: 업 상태 시그니(정면이 비면 대미지) + 센터 루리그(상대 패가 있으면 가드될 수 있다)
  int hits = 0;
  for (const auto& z : f_->zones()) {
    if (z.owner != me_ || z.front == kNoZone) continue;
    const auto& mine = f_->zone(z.id);
    if (mine.empty()) continue;
    const wx_card_info* c = f_->card(mine.back());
    if (!c || (c->flags & 1) || (c->keywords & WX_KW_CANNOT_ATTACK)) continue;
    const auto& front = f_->zone(z.front);
    if (front.empty()) ++hits;
    else blockers.push_back(front.back());
  }
  const bool guard_risk = !cards_in(opp, "hand").empty() && w_["lethal_guard"] >= 0.5;
  if (!guard_risk) ++hits;
  const int need = life(opp) + 1 - hits;  // 라이프가 0일 때 한 번 더 맞으면 진다
  if (need <= 0) return 0;
  return need <= static_cast<int>(blockers.size()) ? need : -1;
}

int Brain::stops_needed(std::vector<uint32_t>& attackers) {
  attackers.clear();
  const uint8_t opp = 1 - me_;
  int hits = 0;
  for (const auto& z : f_->zones()) {
    if (z.owner != opp || z.front == kNoZone) continue;
    const auto& theirs = f_->zone(z.id);
    if (theirs.empty()) continue;
    const wx_card_info* c = f_->card(theirs.back());
    if (!c || (c->flags & 1) || (c->keywords & WX_KW_CANNOT_ATTACK)) continue;
    if (f_->zone(z.front).empty()) {
      ++hits;
      attackers.push_back(theirs.back());
    }
  }
  bool guard = false;  // 내 패에 가드가 있으면 루리그 어택은 막는다
  for (const auto* c : cards_in(me_, "hand"))
    if (card_static(c->cid).guard) guard = true;
  if (!guard) ++hits;
  return std::max(0, hits - life(me_));
}

double Brain::arts_score(const CardStatic& s, uint32_t cid, uint32_t hint) {
  const ArtsProfile& p = profile(cid);
  if (!p.interacts()) return hint == WX_HINT_MAIN ? w_["arts_utility"] : -1;  // 드로·서치 등
  // 평소에는 아낀다. 남은 아츠가 적을수록 더
  const double keep = w_["arts_idle"] - w_["arts_scarce"] / std::max(1, arts_left());
  std::vector<uint32_t> targets;
  std::vector<std::pair<int, int>> powers;  // (파워, 레벨)
  const bool level_sum = w_["arts_level_sum"] >= 0.5;
  auto powers_of = [&](const std::vector<uint32_t>& hs) {
    powers.clear();
    for (uint32_t h : hs)
      if (const wx_card_info* c = f_->card(h)) powers.emplace_back(c->power, level_sum ? c->level : 99);
  };
  if (hint == WX_HINT_MAIN || hint == WX_HINT_PRE_ATTACK) {
    // 킬각: 면을 비워야 이긴다. 모드 아츠는 모드를 맞춰 고르지 못해 계획에서 뺀다
    const int need = faces_needed(targets);
    if (need > 0 && !p.modal) {
      powers_of(targets);
      const int cap = p.clear_capacity(powers);
      if (cap >= need) {
        plan_targets_ = targets;
        return w_["arts_lethal"] - w_["arts_waste"] * (cap - need) - 0.1 * s.cost.size();
      }
    }
    return keep;
  }
  if (hint == WX_HINT_DEFENSE) {
    // 위기: 이번 어택으로 진다. 막는 효과(다운·동결·어택 금지도)
    const int need = stops_needed(targets);
    if (need > 0) {
      powers_of(targets);
      const int cap = p.stop_capacity(powers);
      if (cap > 0) {
        plan_targets_ = targets;
        return w_["arts_defend"] * std::min(cap, need) / need - w_["arts_waste"] * std::max(0, cap - need);
      }
    }
    return keep;
  }
  return -1;
}

const CardStatic& Brain::card_static(uint32_t cid) {
  auto it = cards_.find(cid);
  if (it != cards_.end()) return it->second;
  CardStatic s;
  wx_card_data d{};
  if (cid && reader_ && reader_(user_, cid, &d)) {
    s.known = true;
    s.type = d.type;
    s.color = d.color;
    s.level = d.level;
    s.limit = d.limit;
    s.power = d.power;
    s.cost = parse_cost(d.cost_ena);
    s.guard = d.guard != 0;
    s.life_burst = d.life_burst != 0;
    if (d.lrig_types) s.lrig_types.assign(d.lrig_types, d.lrig_types + d.n_lrig_types);
  }
  return cards_.emplace(cid, std::move(s)).first->second;
}

uint16_t Brain::zone_of(uint8_t owner, const char* name) {
  for (const auto& z : f_->zones())
    if (z.owner == owner && z.name == name) return z.id;
  return kNoZone;
}

std::vector<const wx_card_info*> Brain::cards_in(uint8_t owner, const char* name) {
  std::vector<const wx_card_info*> out;
  const uint16_t z = zone_of(owner, name);
  if (z == kNoZone) return out;
  for (uint32_t h : f_->zone(z))
    if (const wx_card_info* c = f_->card(h)) out.push_back(c);
  return out;
}

double Brain::value(uint32_t handle) {
  const wx_card_info* c = f_->card(handle);
  if (!c || !c->cid) return 0;
  const CardStatic& s = card_static(c->cid);
  if (!s.known) return 0;
  double v = 1;
  if (s.type & kSigni) v += s.level + s.power / 5000.0;
  if (s.type & kSpell) v += 2;
  if (s.guard) v += 2;  // 가드용으로 남긴다
  return v;
}

double Brain::hand_value(uint32_t handle) {
  double v = value(handle);
  const wx_card_info* c = f_->card(handle);
  if (!c || !c->cid) return v;
  const CardStatic& s = card_static(c->cid);
  if (!(s.type & kSigni)) return v;
  int center = 0;
  for (const auto* l : cards_in(me_, "lrig_center")) center = std::max(center, static_cast<int>(l->level));
  if (s.level <= center) return v + w_["keep_playable"];
  if (s.level == center + 1) return v + w_["keep_next_level"];
  return v - w_["keep_far_level"] * (s.level - center - 1);
}

double Brain::threat(uint32_t handle) {
  const wx_card_info* c = f_->card(handle);
  if (!c || !c->cid) return 0;
  // 몸값: 파워·레벨·크러시 위험 키워드. 덱과 무관하다
  double body = c->power / 1000.0 + c->level;
  // 상대 턴(라이프 버스트 등으로 치울 때): 서 있는 시그니는 이번 턴에 더 어택한다(사용자 관전: 다운된 레조나를 치웠다).
  // 어택 불가가 걸린 시그니는 다운과 같다(사용자 2026-12-10: 어택 금지를 같은 시그니에 또 걸지 않게)
  if (c->controller != me_ && f_->game().turn_player != me_ && !(c->flags & 1) && !(c->keywords & WX_KW_CANNOT_ATTACK))
    body += w_["threat_up_attacker"];
  if (c->keywords & (WX_KW_DOUBLE_CRUSH | WX_KW_TRIPLE_CRUSH | WX_KW_ASSASSIN | WX_KW_LANCER | WX_KW_S_LANCER)) body += 3;
  // 제약값 × 내 덱과의 관련도
  double restrict = 0;
  const uint32_t r = restrictions(c->cid);
  for (int k = 0; k < kRestrictKinds; ++k)
    if (r & (1u << k)) restrict += relevance_[k];
  return w_["threat_body"] * body + w_["threat_restrict"] * restrict;
}

bool Brain::choose(const wxframe::FieldModel& f, const Request& r, Rng& rng, std::vector<uint32_t>& out) {
  if (!reader_) return false;
  f_ = &f;
  rng_ = &rng;
  if (f.game().turn_count != turn_) {
    turn_ = f.game().turn_count;
    used_.clear();
    failed_.clear();
    trigger_yes_.clear();
    prev_ = prev_before_ = {};
    placing_ = 0;
  }
  out.clear();
  explain_.clear();
  // 선택지 번호 → 응답 값
  auto value_of = [&](size_t i) -> uint32_t {
    if (r.type == WX_REQ_SELECT_CARDS) return r.options[i].handle;
    if (r.type == WX_REQ_SELECT_OPTION) return r.options[i].value;
    return static_cast<uint32_t>(i);  // 행동 번호, 예/아니오
  };
  const size_t n_opts = r.type == WX_REQ_YES_NO ? 2 : r.options.size();
  bonus_.clear();
  // 행동 이득 모델: 판 특징은 요청마다 한 번
  model_w_ = !model_.empty() && (r.type == WX_REQ_SELECT_ACTION || r.type == WX_REQ_SELECT_CARDS) ? w_["action_model"] : 0;
  if (model_w_ != 0) {
    model_x_.assign(kFeatures + kOptionFeatures, 0.0f);
    features(f, model_x_.data());
  }
  if (exec_.loaded()) {
    const ExecResult x = exec_.on_request(f, r, me_, w_);
    if (x.has_direct) {
      for (size_t i : x.direct)
        if (i < n_opts) {
          out.push_back(value_of(i));
          Explain e;
          e.option = static_cast<uint32_t>(i);
          e.picked = e.direct = true;
          explain_.push_back(e);
        }
      if (r.type == WX_REQ_SELECT_ACTION && !out.empty()) {
        last_valid_ = false;
        const Option& o = r.options[out[0] < r.options.size() ? out[0] : 0];
        const wx_card_info* c = o.handle ? f.card(o.handle) : nullptr;
        pick_ = {true, o.kind, c ? c->cid : 0};
        note_pick();
      }
      return true;
    }
    bonus_ = x.bonus;
  }
  if (r.type == WX_REQ_SELECT_ACTION) return action(r, out);  // 가산점은 행동 점수에 더한다
  const bool ok = choose_base(r, out);
  // 카드 고르기(A5i): 카드 점수표의 고르기 칸 × card_pick을 가산점처럼 얹는다. 기본이 고른 개수는 그대로
  // 고르기 모델(A5k): 판과 견준 카드 특징 × 배운 가중치 × pick_model
  std::vector<double> pv;
  const double wp = r.type == WX_REQ_SELECT_CARDS && !card_values_.empty() ? w_["card_pick"] : 0;
  const double wm = r.type == WX_REQ_SELECT_CARDS && !pick_global_.empty() ? w_["pick_model"] : 0;
  const double wpa = r.type == WX_REQ_SELECT_CARDS ? model_w_ : 0;
  if ((wp != 0 || wm != 0 || wpa != 0) && ok && !out.empty())
    for (size_t i = 0; i < n_opts; ++i) {
      const uint8_t k = pick_kind(f, r, i), hk = pick_hint_kind(f, r, i);
      const wx_card_info* c = k ? f.card(r.options[i].handle) : nullptr;
      pv.push_back(c ? wp * card_value(c->cid, k, hk) + (wm != 0 ? wm * pick_model_value(r, i, k, hk) : 0.0) +
                           (wpa != 0 ? wpa * model_value(r, i) : 0.0)
                     : 0);
    }
  // 효과로 장에 낼 카드(행동 태그 「장에 내기」)를 기억한다: 이어지는 존 고르기가 그 카드의 파워로 존을 고른다
  auto note_placing = [&] {
    if (r.type != WX_REQ_SELECT_CARDS || out.empty()) return;
    for (size_t i = 0; i < n_opts; ++i)
      if (r.options[i].handle == out[0] && (pick_kind(f, r, i) & 0xBF) == 128 + 7) placing_ = out[0];
  };
  if (bonus_.empty() && pv.empty()) {
    if (ok) {
      note_placing();
      for (size_t i = 0; i < n_opts; ++i)
        if (std::find(out.begin(), out.end(), value_of(i)) != out.end()) {
          Explain e;
          e.option = static_cast<uint32_t>(i);
          e.picked = true;
          e.rule = e.total = 10;
          explain_.push_back(e);
        }
    }
    return ok;
  }
  // 가산점을 기본 판단 위에 얹는다: 기본이 고른 것 +10, 거기에 가산점. 고르는 개수는 기본과 같게(기본이 0개면 가산점이 큰 것 1개까지)
  std::vector<std::pair<double, size_t>> v;
  for (size_t i = 0; i < n_opts; ++i) {
    const bool base = ok && std::find(out.begin(), out.end(), value_of(i)) != out.end();
    v.emplace_back((base ? 10.0 : 0.0) + bonus(i) + (pv.empty() ? 0.0 : pv[i]) + rng.below(1000) / 1e6, i);
    Explain e;
    e.option = static_cast<uint32_t>(i);
    e.rule = base ? 10.0 : 0.0;
    e.exec = bonus(i);
    if (!pv.empty() && r.type == WX_REQ_SELECT_CARDS) {
      const uint8_t k = pick_kind(f, r, i), hk = pick_hint_kind(f, r, i);
      const wx_card_info* c = k ? f.card(r.options[i].handle) : nullptr;
      if (c) {
        e.table = wp * card_value(c->cid, k, hk);
        e.model = pv[i] - e.table;
      }
    }
    e.total = v.back().first;
    explain_.push_back(e);
  }
  std::stable_sort(v.begin(), v.end(), [](const auto& a, const auto& b) { return a.first > b.first; });
  size_t k = ok ? out.size() : 0;
  const size_t lo = r.type == WX_REQ_YES_NO ? 1 : std::min<size_t>(r.min, n_opts);
  const size_t hi = r.type == WX_REQ_YES_NO ? 1 : std::min<size_t>(r.max, n_opts);
  if (k == 0 && hi > 0 && !v.empty() && v[0].first > 10) k = 1;
  k = std::clamp(k, lo, hi);
  out.clear();
  for (size_t j = 0; j < k && j < v.size(); ++j) {
    out.push_back(value_of(v[j].second));
    explain_[v[j].second].picked = true;
  }
  note_placing();
  return true;
}

bool Brain::choose_base(const Request& r, std::vector<uint32_t>& out) {
  const wxframe::FieldModel& f = *f_;
  out.clear();
  if (r.type == WX_REQ_YES_NO) {
    // 앙코르(키·카드를 코스트로 아츠를 루리그 덱에 돌림)는 기본으로 안 한다(사용자 관전: 셀렉트 해피 5로 월드엔드 키를 버렸다)
    if (r.hint == WX_HINT_ENCORE) {
      out.push_back(w_["encore"] >= 0.5 ? 1 : 0);
      return true;
    }
    // 같은 카드의 같은 선택 발동은 한 턴에 여러 번까지만(스스로 다시 발동하는 고리를 끊는다: 에나의 카드를 코스트로 → 그 카드를 장에 → 에나로 → 다시 발동)
    if (r.hint == WX_HINT_USE_TRIGGER) {
      const wx_card_info* c = f.card(r.source);
      const uint64_t key = static_cast<uint64_t>(c ? c->cid : 0) << 32 | r.source_desc;
      if (++trigger_yes_[key] > kMaxTriggerYes) {
        out.push_back(0);
        return true;
      }
    }
    out.push_back(1);  // 「〜してもよい」·라이프 버스트 등은 한다
    return true;
  }
  if (r.type == WX_REQ_SELECT_OPTION) {
    if (r.hint == WX_HINT_MODE) return choose_mode(r, out);
    if (r.hint != WX_HINT_ZONE) return false;
    // 내 존은 빈 칸 중 패에서 낼 때와 같은 존 점수(place_score)가 큰 곳. 낼 카드는 바로 앞의 「장에 내기」 고르기(행동 태그)에서
    // 고른 것, 모르면 파워 0으로 본다(정면이 빈 칸 > 막는 칸). 상대 존(치어 어택 등)은 시그니가 있는 첫 칸
    const wx_card_info* pc = placing_ ? f.card(placing_) : nullptr;
    const uint32_t pcid = pc ? pc->cid : 0;
    const int power = pcid ? card_static(pcid).power : 0;
    placing_ = 0;
    double best = 0;
    for (const auto& o : r.options) {
      if (o.value >= f.zones().size()) continue;
      const bool mine = f.zones()[o.value].owner == me_;
      const bool empty = f.zone(static_cast<uint16_t>(o.value)).empty();
      if (mine && empty) {
        double s = place_score(static_cast<uint16_t>(o.value), power, pcid);
        // 상대 턴: 아직 어택할 수 있는(업) 상대 시그니의 정면을 막는 게 먼저(사용자 관전 2026-12-08: 고기방패를 엉뚱한 데 세웠다). 센 것 정면부터
        if (f.game().turn_player != me_) {
          const uint16_t fr = f.zones()[o.value].front;
          const wx_card_info* d = fr != kNoZone && !f.zone(fr).empty() ? f.card(f.zone(fr).back()) : nullptr;
          if (d && !(d->flags & 1) && !(d->keywords & WX_KW_CANNOT_ATTACK)) s += 100 + d->power / 1000.0;
        }        if (out.empty() || s > best) out.assign(1, o.value), best = s;
      } else if (!mine && !empty && out.empty()) {
        out.push_back(o.value);
        return true;
      }
    }
    return !out.empty();
  }
  const uint32_t n = static_cast<uint32_t>(r.options.size());
  const uint32_t lo = std::min(r.min, n), hi = std::min(r.max, n);
  switch (r.hint) {
    case WX_HINT_MULLIGAN:
      return true;  // 引き直さない
    case WX_HINT_START_LRIG:
    case WX_HINT_CENTER_LRIG:
      return start_lrig(r, out);
    case WX_HINT_ENA_CHARGE:
      // 덱이 쓸 에나보다 이미 넉넉하면 차지하지 않는다(사용자 관전: 에나가 넘친다)
      if (lo == 0 && static_cast<double>(cards_in(me_, "ena").size()) >= ena_need() + w_["charge_stop_margin"]) return true;
      pick_by(r, false, &Brain::charge_score, std::max(lo, std::min(hi, 1u)), out);
      return true;
    case WX_HINT_GROW: {
      int best = -1;
      for (const auto& o : r.options) {
        const wx_card_info* c = f.card(o.handle);
        const int lv = c && c->cid ? card_static(c->cid).level : -1;
        if (lv > best) {
          best = lv;
          out.assign(1, o.handle);
        }
      }
      return !out.empty();
    }
    case WX_HINT_PAY_ENA:
      return pay_ena(r, out);
    case WX_HINT_ATTACK_SIGNI:
      return attack_signi(r, out);
    case WX_HINT_ATTACK_LRIG:
      if (hi) out.push_back(r.options[0].handle);
      return true;
    case WX_HINT_GUARD:
      return guard(r, out);
    case WX_HINT_DISCARD:
      pick_by(r, false, &Brain::hand_value, std::max(lo, std::min(hi, 1u)), out);
      return true;
    case WX_HINT_RULE_TRASH:
    case WX_HINT_EXCEED:
      pick_by(r, false, &Brain::value, std::max(lo, std::min(hi, 1u)), out);
      return true;
    case WX_HINT_TARGET:
    case WX_HINT_SELECT:
    case WX_HINT_NONE:
      pick_targets(r, out);
      return !out.empty() || lo == 0;
    default:
      return false;
  }
}

void Brain::pick_by(const Request& r, bool high, double (Brain::*score)(uint32_t), uint32_t k,
                    std::vector<uint32_t>& out) {
  std::vector<std::pair<double, uint32_t>> v;
  for (const auto& o : r.options) v.emplace_back((this->*score)(o.handle), o.handle);
  std::stable_sort(v.begin(), v.end(), [high](const auto& a, const auto& b) { return high ? a.first > b.first : a.first < b.first; });
  for (uint32_t i = 0; i < k && i < v.size(); ++i) out.push_back(v[i].second);
}

void Brain::pick_targets(const Request& r, std::vector<uint32_t>& out) {
  const uint32_t n = static_cast<uint32_t>(r.options.size());
  const uint32_t lo = std::min(r.min, n), hi = std::min(r.max, n);
  uint32_t k = std::max(lo, std::min(hi, 1u));
  // 킬각·위기 계획 중이면 노린 시그니를 「…まで」·「好きな数」 한도까지 다 고른다(ナンバー・バインド로 여러 체를 막는다)
  if (plan_turn_ == turn_) {
    uint32_t planned = 0;
    for (const auto& o : r.options)
      if (std::find(plan_targets_.begin(), plan_targets_.end(), o.handle) != plan_targets_.end()) ++planned;
    k = std::clamp(std::max(k, planned), lo, hi);
  }
  // 상대 카드는 위협이 큰 것, 내 카드는 가치가 큰 것(서치·회수). 섞여 있으면 상대 쪽 먼저
  std::vector<std::pair<double, uint32_t>> v;
  for (const auto& o : r.options) {
    const wx_card_info* c = f_->card(o.handle);
    double s = rng_->below(1000) / 1e6;  // 모르는 카드끼리는 무작위
    if (c && c->cid) s += c->controller != me_ ? 100 + threat(o.handle) : value(o.handle);
    if (plan_turn_ == turn_ && std::find(plan_targets_.begin(), plan_targets_.end(), o.handle) != plan_targets_.end())
      s += 1000;  // 킬각·위기 계획으로 노린 시그니
    v.emplace_back(s, o.handle);
  }
  std::stable_sort(v.begin(), v.end(), [](const auto& a, const auto& b) { return a.first > b.first; });
  for (uint32_t i = 0; i < k && i < v.size(); ++i) out.push_back(v[i].second);
}

int Brain::grow_reserve() {
  // 다음 그로우(센터 레벨 + 1) 코스트 중 가장 싼 것. 그로우할 루리그가 없으면 0
  int level = -1;
  for (const auto* c : cards_in(me_, "lrig_center")) level = std::max(level, c->level);
  int best = -1;
  for (const auto* c : cards_in(me_, "lrig_deck")) {
    const CardStatic& s = card_static(c->cid);
    if (!(s.type & kLrig) || s.level != level + 1) continue;
    const int cost = static_cast<int>(s.cost.size());
    if (best < 0 || cost < best) best = cost;
  }
  return static_cast<int>(std::lround(std::max(best, 0) * w_["grow_reserve"]));
}

bool Brain::action(const Request& r, std::vector<uint32_t>& out) {
  const bool main = r.hint == WX_HINT_MAIN;
  const bool danger = life(me_) <= 1;
  const int ena = static_cast<int>(cards_in(me_, "ena").size());
  const int reserve = main ? grow_reserve() : 0;
  double best = -1e9;
  size_t pick = 0;
  ActKey pick_key{};
  for (size_t i = 0; i < r.options.size(); ++i) {
    const Option& o = r.options[i];
    const wx_card_info* c = o.handle ? f_->card(o.handle) : nullptr;
    const uint32_t cid = c ? c->cid : 0;
    const CardStatic& s = card_static(cid);
    double sc = 0;
    switch (o.kind) {
      case WX_ACT_END:
        sc = 0;
        break;
      case WX_ACT_PLAY_SIGNI:
        sc = !main ? -1
             : f_->zone(o.zone).empty()
                 ? w_["act_signi"] + s.level * w_["act_signi_level"] + s.power / 2000.0 + place_score(o.zone, s.power, cid)
                 : -20;
        break;
      case WX_ACT_GROW:
        sc = main ? w_["act_grow"] : -1;
        break;
      case WX_ACT_KEY:
        sc = main ? w_["act_key"] : -1;
        break;
      case WX_ACT_RESONA:
        sc = main ? w_["act_resona"] : -1;
        break;
      case WX_ACT_USE:
        if (s.type & kArts) {
          sc = arts_score(s, cid, r.hint);
          // 이번 턴 어택 금지뿐인 아츠(ナンバー・バインド 등)는 내 턴에 쓰면 아무 일도 없다(사용자 관전 2026-12-03)
          if (f_->game().turn_player == me_ && profile(cid).idle_on_own_turn) sc = -1e6;
          // 킬각이 아니면 다음 턴 그로우할 에나를 남긴다
          if (sc > 0 && main && sc < w_["arts_lethal"] / 2 && ena - static_cast<int>(s.cost.size()) < reserve) sc = -2;
        } else if (main && ena - static_cast<int>(s.cost.size()) < reserve) {
          sc = -2;  // 다음 턴 그로우할 에나를 남긴다
        } else if (main) {
          sc = (s.type & kSpell) ? w_["act_spell"] : (s.type & kPiece) ? w_["act_piece"] : w_["act_ability"];
        } else {
          sc = r.hint == WX_HINT_DEFENSE && danger ? 6 : -1;
        }
        break;
      case WX_ACT_ABILITY:
        sc = main ? w_["act_ability"] : -1;
        // 「このキーを場から…置く」가 코스트인 【起】: 장의 키를 잃는다
        if (main && (s.type & kKey) && line_has(cid, o.desc, &CardProps::key_leave))
          sc -= w_["key_sacrifice"];
        // 정면이 빈 시그니가 다운이 코스트인 【起】를 쓰면 대미지를 넣을 어택을 버린다(사용자 관전: ミヤコケシ)
        if (main && (s.type & kSigni) && c && !(c->flags & 1) && front_open(c->zone) &&
            line_has(cid, o.desc, &CardProps::down_cost))
          sc -= w_["down_ability_open_lane"];
        break;
      case WX_ACT_REMOVE:
        sc = -30;
        break;
      default:
        sc = -1;
    }
    const ActKey key{o.kind, cid, o.kind == WX_ACT_PLAY_SIGNI ? o.zone : o.effect};
    if (o.kind != WX_ACT_END) {
      if (failed_.count(key) || pointless(o)) sc = -1e6;
      if (auto u = used_.find(key); u != used_.end()) sc -= w_["act_repeat"] * u->second;
    }
    Explain e;
    e.option = static_cast<uint32_t>(i);
    e.rule = sc;
    // 셀프 플레이에서 배운 카드 점수. 상대 턴(방어 아츠 등)은 몰릴 때 쓰는 선택 편향이 커서 따로 둔다
    if (const uint32_t tc = table_cid(o, cid); o.kind != WX_ACT_END && tc) {
      e.table = w_[f_->game().turn_player == me_ ? "card_value" : "card_value_opp"] * card_value(tc, o.kind);
      e.combo = w_["combo_value"] * combo_value(tc, o.kind);  // 같은 턴 직전 행동과의 연계(A5f)
      sc += e.table + e.combo;
    }
    // 행동 이득 모델(3-6): 끝내기도 후보로 예측한다
    if (model_w_ != 0) {
      e.model = model_w_ * model_value(r, i);
      sc += e.model;
    }
    e.exec = bonus(i);
    sc += e.exec;                    // executor 규칙 가산점
    sc += rng_->below(1000) / 1e5;  // 같은 점수는 무작위로
    e.total = sc;
    explain_.push_back(e);
    if (sc > best) {
      best = sc;
      pick = i;
      pick_key = key;
    }
  }
  out.push_back(static_cast<uint32_t>(pick));
  explain_[pick].picked = true;
  // 아츠를 킬각·위기 계획으로 골랐으면 이 턴의 대상 고르기에서 그 시그니를 먼저
  if (r.options[pick].kind == WX_ACT_USE) {
    const wx_card_info* c = f_->card(r.options[pick].handle);
    if (c && (card_static(c->cid).type & kArts) && !plan_targets_.empty() && best >= w_["arts_defend"] / 2)
      plan_turn_ = turn_;
  }
  pick_ = {true, r.options[pick].kind,
           table_cid(r.options[pick], r.options[pick].handle && f_->card(r.options[pick].handle) ? f_->card(r.options[pick].handle)->cid : 0)};
  note_pick();
  last_valid_ = r.options[pick].kind != WX_ACT_END;
  if (last_valid_) {
    last_ = pick_key;
    ++used_[pick_key];
  }
  return true;
}

void Brain::on_failed(const Request&) {
  if (last_valid_) failed_[last_] = true;
}

// 시작 루리그(디바는 3체): 루리그 덱에 그로우할 카드(같은 루리그 타입, 레벨 1 이상)가 가장 많은 루리그를 센터로,
// 나머지는 어시스트 루리그 카드가 많은 순. 신경망이 1장만 골라 어시스트 없이, 그로우할 수 없는 센터로 시작했다(2026-12-15)
bool Brain::start_lrig(const Request& r, std::vector<uint32_t>& out) {
  const auto deck = cards_in(me_, "lrig_deck");
  auto growth = [&](const wx_card_info* c, uint32_t kind) {
    const auto& base = card_static(c->cid).lrig_types;
    int n = 0;
    for (const auto* d : deck) {
      const CardStatic& s = card_static(d->cid);
      if (!(s.type & kind) || s.level < 1) continue;
      n += std::any_of(s.lrig_types.begin(), s.lrig_types.end(),
                       [&](uint32_t t) { return std::find(base.begin(), base.end(), t) != base.end(); });
    }
    return n;
  };
  std::vector<std::pair<const wx_card_info*, uint32_t>> opts;
  for (const auto& o : r.options)
    if (const wx_card_info* c = f_->card(o.handle); c && c->cid) opts.push_back({c, o.handle});
  int center = -1, best = -1;
  for (size_t i = 0; i < opts.size(); ++i)
    if ((card_static(opts[i].first->cid).type & kLrig) && growth(opts[i].first, kLrig) > best)
      best = growth(opts[i].first, kLrig), center = static_cast<int>(i);
  if (center < 0) return false;
  out.assign(1, opts[center].second);
  if (r.hint != WX_HINT_START_LRIG || r.max < 3 || opts.size() < 3) return true;
  std::vector<size_t> rest;
  for (size_t i = 0; i < opts.size(); ++i)
    if (static_cast<int>(i) != center) rest.push_back(i);
  std::stable_sort(rest.begin(), rest.end(),
                   [&](size_t a, size_t b) { return growth(opts[a].first, kAssist) > growth(opts[b].first, kAssist); });
  out.push_back(opts[rest[0]].second);
  out.push_back(opts[rest[1]].second);
  return true;
}

bool Brain::pay_ena(const Request& r, std::vector<uint32_t>& out) {
  const wx_card_info* src = r.source ? f_->card(r.source) : nullptr;
  if (!src || !src->cid) return false;
  std::vector<uint8_t> sym = card_static(src->cid).cost;
  const size_t n = std::min<size_t>(r.max, r.options.size());
  // 코스트가 효과로 바뀌었으면 《無》를 빼거나 더해 맞춘다
  while (sym.size() > n) {
    auto it = std::find(sym.rbegin(), sym.rend(), kAnyColor);
    if (it == sym.rend()) return false;
    sym.erase(std::next(it).base());
  }
  while (sym.size() < n) sym.push_back(kAnyColor);
  // 한 색만 맞는 기호부터
  std::stable_sort(sym.begin(), sym.end(), [](uint8_t a, uint8_t b) { return std::popcount(a) < std::popcount(b); });
  std::vector<bool> used(r.options.size(), false);
  for (uint8_t s : sym) {
    int best = -1;
    double best_cost = 1e18;
    for (size_t i = 0; i < r.options.size(); ++i) {
      if (used[i]) continue;
      const wx_card_info* c = f_->card(r.options[i].handle);
      const uint8_t col = c ? c->color : 0;
      if (s != kAnyColor && !(col & s)) continue;
      // 덱이 많이 요구하는 색·여러 색 카드는 남긴다
      const double cost = w_["ena_demand"] * demand(col) + w_["ena_multicolor"] * std::popcount(col);
      if (cost < best_cost) {
        best_cost = cost;
        best = static_cast<int>(i);
      }
    }
    if (best < 0) return false;
    used[best] = true;
    out.push_back(r.options[best].handle);
  }
  return out.size() >= r.min;
}

bool Brain::attack_signi(const Request& r, std::vector<uint32_t>& out) {
  double best = -1;
  for (const auto& o : r.options) {
    const wx_card_info* c = f_->card(o.handle);
    if (!c) continue;
    double sc = 1;
    const uint16_t front = c->zone < f_->zones().size() ? f_->zones()[c->zone].front : kNoZone;
    const auto& in_front = front == kNoZone ? std::vector<uint32_t>{} : f_->zone(front);
    const wx_card_info* d = in_front.empty() ? nullptr : f_->card(in_front.back());
    if (!d) sc = 10 + c->power / 1000.0;  // 정면이 비면 대미지
    else if (c->power >= d->power) sc = 6;  // 배니시
    if (sc > best) {
      best = sc;
      out.assign(1, o.handle);
    }
  }
  return true;  // 어택은 손해가 없으니 늘 한다
}

bool Brain::guard(const Request& r, std::vector<uint32_t>& out) {
  // 라이프 1장의 값과 가드 카드 1장의 값을 비교한다. 이번 대미지로 지면 늘 막는다
  const int l = life(me_);
  if (r.options.empty() || r.max == 0) return true;
  const double life_value = w_["guard_life"] + w_["guard_life_low"] / (l + 1);
  const double card_value = w_["guard_card"] + w_["guard_scarce"] / static_cast<double>(r.options.size());
  if (l == 0 || life_value > card_value) pick_by(r, false, &Brain::value, 1, out);
  return true;
}

}  // namespace wxai_impl
