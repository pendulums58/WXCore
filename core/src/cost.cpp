#include "cost.h"

#include "carddata.h"

namespace wx {

namespace {
uint8_t color_of_letter(char ch) {
  switch (ch) {
    case 'W': return COLOR_WHITE;
    case 'R': return COLOR_RED;
    case 'U': return COLOR_BLUE;
    case 'G': return COLOR_GREEN;
    case 'B': return COLOR_BLACK;
    default: return 0;  // C
  }
}

// 색 기호를 카드에 하나씩 대응(이분 매칭, 증가 경로)
bool augment(const std::vector<uint8_t>& sym, const std::vector<uint8_t>& colors, size_t s,
             std::vector<int>& owner, std::vector<bool>& seen) {
  for (size_t c = 0; c < colors.size(); ++c) {
    if (!(colors[c] & sym[s]) || seen[c]) continue;
    seen[c] = true;
    if (owner[c] < 0 || augment(sym, colors, static_cast<size_t>(owner[c]), owner, seen)) {
      owner[c] = static_cast<int>(s);
      return true;
    }
  }
  return false;
}

bool colored_match(const std::vector<uint8_t>& cost, const std::vector<uint8_t>& colors) {
  std::vector<uint8_t> sym;
  for (uint8_t s : cost)
    if (s) sym.push_back(s);
  std::vector<int> owner(colors.size(), -1);
  for (size_t s = 0; s < sym.size(); ++s) {
    std::vector<bool> seen(colors.size(), false);
    if (!augment(sym, colors, s, owner, seen)) return false;
  }
  return true;
}
}  // namespace

std::vector<uint8_t> parse_ena_cost(const std::string& cost) {
  std::vector<uint8_t> out;
  uint8_t cur = 0;
  bool in = false, colorless = false;
  for (char ch : cost) {
    if (ch == '{') {
      in = true;
      cur = 0;
      colorless = false;
    } else if (ch == '}') {
      if (in) out.push_back(colorless ? 0 : cur);
      in = false;
    } else if (in && ch != '/') {
      if (ch == 'C') colorless = true;
      cur |= color_of_letter(ch);
    }
  }
  return out;
}

std::string reduce_ena_cost(std::string cost, const std::string& symbols) {
  for (size_t i = 0; i < symbols.size();) {
    const size_t end = symbols.find('}', i);
    if (end == std::string::npos) break;
    const std::string sym = symbols.substr(i, end - i + 1);
    if (const size_t at = cost.find(sym); at != std::string::npos) cost.erase(at, sym.size());
    i = end + 1;
  }
  return cost;
}

namespace {
struct Slot {
  uint8_t colors;
  bool colorless;
  bool must;  // 반드시 기호 하나를 내야 한다(고른 카드·여러 기호로 쓰는 카드)
};

bool fits(uint8_t s, const Slot& t) { return s ? (t.colors & s) != 0 : t.colorless; }

// 모든 기호와 must 슬롯을 덮는 대응이 있는가. must 슬롯을 먼저 채우고, 남은 기호를 증가 경로로 넣는다
// (증가 경로는 이미 대응된 슬롯을 풀지 않으므로 must가 유지된다)
bool match_slots(const std::vector<uint8_t>& sym, const std::vector<Slot>& slots) {
  std::vector<int> sym_of(slots.size(), -1), slot_of(sym.size(), -1);
  std::vector<bool> seen;
  auto from_slot = [&](auto& self, size_t t) -> bool {
    for (size_t s = 0; s < sym.size(); ++s) {
      if (seen[s] || !fits(sym[s], slots[t])) continue;
      seen[s] = true;
      if (slot_of[s] < 0 || self(self, static_cast<size_t>(slot_of[s]))) {
        slot_of[s] = static_cast<int>(t);
        sym_of[t] = static_cast<int>(s);
        return true;
      }
    }
    return false;
  };
  auto from_sym = [&](auto& self, size_t s) -> bool {
    for (size_t t = 0; t < slots.size(); ++t) {
      if (seen[t] || !fits(sym[s], slots[t])) continue;
      seen[t] = true;
      if (sym_of[t] < 0 || self(self, static_cast<size_t>(sym_of[t]))) {
        sym_of[t] = static_cast<int>(s);
        slot_of[s] = static_cast<int>(t);
        return true;
      }
    }
    return false;
  };
  for (size_t t = 0; t < slots.size(); ++t) {
    if (!slots[t].must) continue;
    seen.assign(sym.size(), false);
    if (!from_slot(from_slot, t)) return false;
  }
  for (size_t s = 0; s < sym.size(); ++s) {
    if (slot_of[s] >= 0) continue;
    seen.assign(slots.size(), false);
    if (!from_sym(from_sym, s)) return false;
  }
  return true;
}

// 여러 기호를 낼 수 있는 카드마다 쓰는 방법(안 씀·하나·k개)을 정해 본다. 그런 카드는 많지 않다(8장까지만 나눠 본다)
bool pay_search(const std::vector<uint8_t>& sym, const std::vector<PaySource>& src, bool exact) {
  std::vector<Slot> base;
  std::vector<const PaySource*> multi;
  for (const PaySource& s : src) {
    if (s.multi_max && multi.size() < 8) multi.push_back(&s);
    else if (s.single) base.push_back({s.colors, s.colorless, exact});
    else if (exact) return false;
  }
  std::vector<Slot> slots = base;
  auto rec = [&](auto& self, size_t i) -> bool {
    if (i == multi.size()) {
      if (exact ? slots.size() != sym.size() : slots.size() < sym.size()) return false;
      return match_slots(sym, slots);
    }
    const PaySource& s = *multi[i];
    const size_t mark = slots.size();
    if (!exact && self(self, i + 1)) return true;  // 쓰지 않는다
    if (s.single) {
      slots.push_back({s.colors, s.colorless, exact});
      if (self(self, i + 1)) return true;
      slots.resize(mark);
    }
    for (uint8_t k = s.multi_min; k <= s.multi_max; ++k) {
      for (uint8_t j = 0; j < k; ++j) slots.push_back({s.multi_colors, s.multi_colorless, true});
      if (self(self, i + 1)) return true;
      slots.resize(mark);
    }
    return false;
  };
  return rec(rec, 0);
}
}  // namespace

bool pay_exact(const std::vector<uint8_t>& cost, const std::vector<PaySource>& picked) {
  if (cost.empty()) return picked.empty();
  return pay_search(cost, picked, true);
}

bool pay_possible(const std::vector<uint8_t>& cost, const std::vector<PaySource>& all) {
  return cost.empty() || pay_search(cost, all, false);
}

bool ena_pays(const std::vector<uint8_t>& cost, const std::vector<uint8_t>& colors) {
  return colors.size() == cost.size() && colored_match(cost, colors);
}

bool ena_can_pay(const std::vector<uint8_t>& cost, const std::vector<uint8_t>& colors) {
  return colors.size() >= cost.size() && colored_match(cost, colors);
}

}  // namespace wx
