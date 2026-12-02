// 점수 함수 v0(손으로 정한 규칙과 점수). 판 복제가 없으므로 행동 뒤의 판은 보지 않고,
// 행동 자체와 지금 판(뷰 메시지 + UPDATE)으로만 고른다(설계 3-1)
#include "ai_brain.h"

#include <algorithm>
#include <bit>
#include <cstring>

namespace wxai_impl {

namespace {

constexpr uint32_t kLrig = 1u << 0, kSigni = 1u << 1, kArts = 1u << 2, kSpell = 1u << 3, kPiece = 1u << 6;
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

}  // namespace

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

double Brain::threat(uint32_t handle) {
  const wx_card_info* c = f_->card(handle);
  if (!c || !c->cid) return 0;
  double v = c->power / 1000.0 + c->level;
  if (c->keywords & (WX_KW_DOUBLE_CRUSH | WX_KW_TRIPLE_CRUSH | WX_KW_ASSASSIN | WX_KW_LANCER | WX_KW_S_LANCER)) v += 3;
  return v;
}

bool Brain::choose(const wxframe::FieldModel& f, const Request& r, Rng& rng, std::vector<uint32_t>& out) {
  if (!reader_) return false;
  f_ = &f;
  rng_ = &rng;
  if (f.game().turn_count != turn_) {
    turn_ = f.game().turn_count;
    used_.clear();
    failed_.clear();
  }
  out.clear();
  if (r.type == WX_REQ_SELECT_ACTION) return action(r, out);
  if (r.type == WX_REQ_YES_NO) {
    out.push_back(1);  // 「〜してもよい」·라이프 버스트·앙코르 등은 한다
    return true;
  }
  if (r.type == WX_REQ_SELECT_OPTION) {
    if (r.hint != WX_HINT_ZONE) return false;
    // 내 존은 빈 칸, 상대 존(치어 어택 등)은 시그니가 있는 칸
    for (const auto& o : r.options) {
      if (o.value >= f.zones().size()) continue;
      const bool mine = f.zones()[o.value].owner == me_;
      if (f.zone(static_cast<uint16_t>(o.value)).empty() == mine) {
        out.push_back(o.value);
        return true;
      }
    }
    return false;
  }
  const uint32_t n = static_cast<uint32_t>(r.options.size());
  const uint32_t lo = std::min(r.min, n), hi = std::min(r.max, n);
  switch (r.hint) {
    case WX_HINT_MULLIGAN:
      return true;  // 引き直さない
    case WX_HINT_ENA_CHARGE:
      pick_by(r, false, &Brain::value, std::max(lo, std::min(hi, 1u)), out);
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
  const uint32_t k = std::max(lo, std::min(hi, 1u));
  // 상대 카드는 위협이 큰 것, 내 카드는 가치가 큰 것(서치·회수). 섞여 있으면 상대 쪽 먼저
  std::vector<std::pair<double, uint32_t>> v;
  for (const auto& o : r.options) {
    const wx_card_info* c = f_->card(o.handle);
    double s = rng_->below(1000) / 1e6;  // 모르는 카드끼리는 무작위
    if (c && c->cid) s += c->controller != me_ ? 100 + threat(o.handle) : value(o.handle);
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
  return std::max(best, 0);
}

bool Brain::action(const Request& r, std::vector<uint32_t>& out) {
  const bool main = r.hint == WX_HINT_MAIN;
  const bool danger = life(me_) <= 1;
  const int ena = static_cast<int>(cards_in(me_, "ena").size());
  const int reserve = main ? grow_reserve() : 0;
  bool opp_signi = false;
  for (const char* z : {"signi_left", "signi_center", "signi_right"})
    if (!cards_in(1 - me_, z).empty()) opp_signi = true;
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
        sc = !main ? -1 : f_->zone(o.zone).empty() ? 20 + s.level * 3 + s.power / 2000.0 : -20;
        break;
      case WX_ACT_GROW:
        sc = main ? 40 : -1;
        break;
      case WX_ACT_KEY:
        sc = main ? 30 : -1;
        break;
      case WX_ACT_RESONA:
        sc = main ? 25 : -1;
        break;
      case WX_ACT_USE:
        if (main && ena - static_cast<int>(s.cost.size()) < reserve)
          sc = -2;  // 다음 턴 그로우할 에나를 남긴다
        else if (main)
          sc = (s.type & kSpell) ? 12 : (s.type & kPiece) ? 10 : (s.type & kArts) ? (opp_signi ? 8 : 3) : 5;
        else
          sc = r.hint == WX_HINT_DEFENSE && danger ? 6 : -1;
        break;
      case WX_ACT_ABILITY:
        sc = main ? 5 : -1;
        break;
      case WX_ACT_REMOVE:
        sc = -30;
        break;
      default:
        sc = -1;
    }
    const ActKey key{o.kind, cid, o.kind == WX_ACT_PLAY_SIGNI ? o.zone : o.effect};
    if (o.kind != WX_ACT_END) {
      if (failed_.count(key)) sc = -1e6;
      if (auto u = used_.find(key); u != used_.end()) sc -= 15.0 * u->second;
    }
    sc += rng_->below(1000) / 1e5;  // 같은 점수는 무작위로
    if (sc > best) {
      best = sc;
      pick = i;
      pick_key = key;
    }
  }
  out.push_back(static_cast<uint32_t>(pick));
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
  uint8_t keep = 0;  // 센터 루리그 색은 남긴다
  for (const auto* c : cards_in(me_, "lrig_center")) keep |= c->color;
  std::vector<bool> used(r.options.size(), false);
  for (uint8_t s : sym) {
    int best = -1, best_cost = 1 << 30;
    for (size_t i = 0; i < r.options.size(); ++i) {
      if (used[i]) continue;
      const wx_card_info* c = f_->card(r.options[i].handle);
      const uint8_t col = c ? c->color : 0;
      if (s != kAnyColor && !(col & s)) continue;
      const int cost = std::popcount(col) * 4 + ((col & keep) ? 2 : 0);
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
  // 이번 대미지로 지면 반드시, 라이프가 적고 가드가 넉넉하면 막는다
  const int l = life(me_);
  if (r.options.empty() || r.max == 0) return true;
  if (l == 0 || (l <= 2 && r.options.size() >= 2)) pick_by(r, false, &Brain::value, 1, out);
  return true;
}

}  // namespace wxai_impl
