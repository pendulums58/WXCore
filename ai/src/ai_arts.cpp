#include "ai_arts.h"

#include <algorithm>

namespace wxai_impl {

namespace {

bool has(const std::string& s, const char* a) { return s.find(a) != std::string::npos; }

// 전각 숫자(０~９)·전각 마이너스(－)를 ASCII로
std::string normalize(const std::string& s) {
  std::string out;
  for (size_t i = 0; i < s.size(); ++i) {
    const auto b = [&](size_t k) { return static_cast<unsigned char>(s[i + k]); };
    if (i + 2 < s.size() && b(0) == 0xEF && b(1) == 0xBC && b(2) >= 0x90 && b(2) <= 0x99) {
      out += static_cast<char>('0' + (b(2) - 0x90));
      i += 2;
    } else if (i + 2 < s.size() && b(0) == 0xEF && b(1) == 0xBC && b(2) == 0x8D) {
      out += '-';
      i += 2;
    } else {
      out += s[i];
    }
  }
  return out;
}

// pos부터 숫자를 읽는다. 없으면 -1
int number_at(const std::string& s, size_t pos) {
  int v = -1;
  while (pos < s.size() && s[pos] >= '0' && s[pos] <= '9') v = (v < 0 ? 0 : v * 10) + (s[pos++] - '0');
  return v;
}

// 「シグニN体」「シグニをN体」의 N. 없으면 1
int count_of(const std::string& s) {
  if (has(s, "すべてのシグニ")) return ArtsClause::kAll;
  const std::string signi = "シグニ";
  for (size_t p = s.find(signi); p != std::string::npos; p = s.find(signi, p + 1)) {
    size_t q = p + signi.size();
    if (s.compare(q, 3, "を") == 0) q += 3;
    const int n = number_at(s, q);
    if (n > 0) return n;
  }
  return 1;
}

// 「…」 안은 얻게 하는 능력 문장이라 지금 거는 효과가 아니다. 「アタックできない」만 남긴다(어택 금지를 얻게 함)
std::string strip_quotes(const std::string& s) {
  std::string out, inner;
  int depth = 0;
  for (size_t i = 0; i < s.size(); ++i) {
    if (s.compare(i, 3, "「") == 0) {
      if (depth++ == 0) inner.clear();
      i += 2;
    } else if (s.compare(i, 3, "」") == 0 && depth > 0) {
      if (--depth == 0 && has(inner, "アタックできない")) out += "アタックできない";
      i += 2;
    } else if (depth > 0) {
      inner += s[i];
    } else {
      out += s[i];
    }
  }
  return out;
}

// 「パワーN以下の」「パワーN以上の」
void power_range(const std::string& s, ArtsClause& c) {
  const std::string key = "パワー";
  for (size_t p = s.find(key); p != std::string::npos; p = s.find(key, p + 1)) {
    size_t q = p + key.size();
    const int n = number_at(s, q);
    if (n <= 0) continue;
    while (q < s.size() && s[q] >= '0' && s[q] <= '9') ++q;
    if (s.compare(q, 6, "以下") == 0) c.max_power = n;
    if (s.compare(q, 6, "以上") == 0) c.min_power = n;
  }
}

// 「パワーを－N」「パワーをそれぞれ－N」의 N. 없으면 0
int minus_of(const std::string& s) {
  for (const char* key : {"パワーを-", "パワーをそれぞれ-"}) {
    const size_t m = s.find(key);
    if (m != std::string::npos) {
      const int n = number_at(s, m + std::string(key).size());
      if (n > 0) return n;
    }
  }
  return 0;
}

std::vector<std::string> sentences(const std::string& s) {
  std::vector<std::string> out;
  std::string cur;
  for (size_t i = 0; i < s.size(); ++i) {
    if (s[i] == '\n' || s.compare(i, 3, "。") == 0) {
      if (!cur.empty()) out.push_back(cur);
      cur.clear();
      if (s[i] != '\n') i += 2;
    } else {
      cur += s[i];
    }
  }
  if (!cur.empty()) out.push_back(cur);
  return out;
}

}  // namespace

ArtsProfile parse_arts(const std::string& ja) {
  ArtsProfile p;
  const std::string t = strip_quotes(normalize(ja));
  p.modal = has(t, "以下の") && has(t, "選ぶ");
  bool other = false, this_turn_ban = true;  // 어택 금지 말고 다른 효과 문장이 있나, 어택 금지가 모두 이번 턴뿐인가
  bool side = false, future = false;         // 상대 시그니 말고 다른 효과 문장이 있나, 「次の」(나중에 거는 효과)가 있나
  for (const std::string& s : sentences(t)) {
    // 코스트·사용 조건 문장은 효과가 아니다
    const bool rule = has(s, "使用コスト") || has(s, "使用する際") || has(s, "ベット") || has(s, "アンコール") || has(s, "使用できない");
    if (!has(s, "対戦相手") || !has(s, "シグニ")) {
      if (!rule) other = side = true;
      continue;
    }
    if (has(s, "次の")) future = true;
    // 조건이 맞으면 바뀌거나 더하는 문장은 믿지 않는다(기본 면 수만)
    if (has(s, "代わりに") || has(s, "追加で")) {
      p.variable = true;
      other = side = true;
      continue;
    }
    if (has(s, "場合")) p.variable = true;
    ArtsClause c;
    c.count = count_of(s);
    power_range(s, c);
    // 「レベルの合計がN以下になるように好きな数」(ナンバー・バインド 등)
    if (size_t lv = s.find("レベルの合計が"); lv != std::string::npos && has(s, "好きな数")) {
      const int n = number_at(s, lv + std::string("レベルの合計が").size());
      if (n > 0) {
        c.level_sum = n;
        c.count = ArtsClause::kAll;
      }
    }
    // 같은 문장에 여럿이면 센 것 하나: 비움 > 마이너스 > 어택 금지 > 다운 > 동결
    if (has(s, "バニッシュ") || has(s, "手札に戻") || has(s, "トラッシュに置") || has(s, "エナゾーンに置") ||
        (has(s, "デッキ") && has(s, "に置")) || has(s, "除外") || has(s, "ライフクロスに加え")) {
      c.kind = ArtsClause::Clear;
    } else if (const int m = minus_of(s); m > 0) {
      c.kind = ArtsClause::Minus;
      c.minus = m;
      c.max_power = c.min_power = 0;  // 「パワーを－N」의 N을 파워 조건으로 읽지 않는다
    } else if (has(s, "アタックできない") || has(s, "アタックを無効")) {
      c.kind = ArtsClause::NoAttack;
      if (!has(s, "ターン終了時まで") || has(s, "次の")) this_turn_ban = false;
      if (has(s, "二度目")) c.count = std::max(c.count, 2);  // 「一度目か二度目のアタックを無効」
    } else if (has(s, "ダウン")) {
      c.kind = ArtsClause::Down;
    } else if (has(s, "凍結")) {
      c.kind = ArtsClause::Freeze;
    } else {
      if (!rule) other = side = true;
      continue;  // 상대 시그니가 나오지만 거는 효과가 아니다(조건 등)
    }
    if (c.kind != ArtsClause::NoAttack) other = true;
    p.clauses.push_back(c);
  }
  p.idle_on_own_turn = !p.clauses.empty() && !p.modal && !other && this_turn_ban;
  p.needs_targets = !p.clauses.empty() && !p.modal && !side && !future;
  if (has(t, "レベルを無視して") && has(t, "グロウ"))
    for (int n = 1; n <= 5 && !p.grow_skip_level; ++n)
      if (has(t, ("レベル" + std::to_string(n) + "のルリグ").c_str())) p.grow_skip_level = n;
  return p;
}

namespace {

// targets: (파워, 레벨)
int capacity(const ArtsProfile& p, const std::vector<std::pair<int, int>>& targets, bool stop) {
  const int n = static_cast<int>(targets.size());
  int fixed = 0, minus_best = 0;
  for (const ArtsClause& c : p.clauses) {
    if (c.kind == ArtsClause::Clear || (stop && c.kind != ArtsClause::Minus)) {
      std::vector<int> levels;
      for (const auto& [pw, lv] : targets)
        if (c.fits(pw)) levels.push_back(lv);
      int ok = static_cast<int>(levels.size());
      if (c.level_sum > 0) {  // 레벨 낮은 것부터 합이 N 이하가 되는 만큼
        std::sort(levels.begin(), levels.end());
        int sum = 0;
        ok = 0;
        for (int lv : levels) {
          if (sum + lv > c.level_sum) break;
          sum += lv;
          ++ok;
        }
      }
      fixed += std::min(c.count, ok);
    } else if (c.kind == ArtsClause::Minus) {
      const int weak = static_cast<int>(std::count_if(targets.begin(), targets.end(), [&](const auto& t) { return t.first <= c.minus; }));
      minus_best = std::max(minus_best, std::min(c.count, weak));
    }
  }
  return std::min(n, fixed + minus_best);
}

}  // namespace

int ArtsProfile::clear_capacity(const std::vector<std::pair<int, int>>& t) const { return capacity(*this, t, false); }
int ArtsProfile::stop_capacity(const std::vector<std::pair<int, int>>& t) const { return capacity(*this, t, true); }

std::string ArtsProfile::describe() const {
  static const char* kNames[] = {"비움", "다운", "동결", "어택금지", "파워-"};
  std::string out;
  for (const ArtsClause& c : clauses) {
    if (!out.empty()) out += ", ";
    out += kNames[c.kind];
    if (c.kind == ArtsClause::Minus) out += std::to_string(c.minus);
    out += c.count == ArtsClause::kAll ? "(전체)" : "×" + std::to_string(c.count);
    if (c.level_sum) out += "(레벨 합" + std::to_string(c.level_sum) + "이하)";
    if (c.max_power) out += "(파워" + std::to_string(c.max_power) + "이하)";
    if (c.min_power) out += "(파워" + std::to_string(c.min_power) + "이상)";
  }
  if (out.empty()) out = "상대 시그니에 안 걸림";
  if (modal) out += " [모드]";
  if (variable) out += " [가변]";
  if (idle_on_own_turn) out += " [내 턴 무효]";
  return out;
}

}  // namespace wxai_impl
