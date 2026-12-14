#include "ai_props.h"

#include <cstdlib>
#include <sstream>
#include <vector>

namespace wxai_impl {

namespace {

bool has(const std::string& s, const char* a) { return s.find(a) != std::string::npos; }

// 능력 줄은 「【」로 시작한다. 한 줄 안의 줄바꿈은 이어 붙인다(설명 번호 slot 16+i가 i번째 줄)
std::vector<std::string> ability_lines(const std::string& t) {
  std::vector<std::string> lines;
  size_t pos = 0;
  while (pos <= t.size()) {
    const size_t nl = t.find('\n', pos);
    const std::string line = t.substr(pos, nl == std::string::npos ? std::string::npos : nl - pos);
    if (lines.empty() || line.rfind("【", 0) == 0) lines.push_back(line);
    else lines.back() += line;
    if (nl == std::string::npos) break;
    pos = nl + 1;
  }
  return lines;
}

// 제약 종류(Brain의 Restrict 비트와 같은 순서): 트래시 봉쇄, 리미트 감소, 효과를 받지 않음, 어택 금지, 그로우 금지
uint32_t restrictions(const std::string& t) {
  uint32_t r = 0;
  if (has(t, "対戦相手のトラッシュ") && (has(t, "能力を失") || has(t, "場に出せない") || has(t, "使用できない"))) r |= 1u << 0;
  if (has(t, "対戦相手") && has(t, "リミット") && (has(t, "－") || has(t, "-") || has(t, "減"))) r |= 1u << 1;
  if (has(t, "効果を受けない") && (has(t, "このシグニは") || has(t, "あなたのシグニは"))) r |= 1u << 2;
  if (has(t, "対戦相手") && has(t, "アタックできない")) r |= 1u << 3;
  if (has(t, "対戦相手") && has(t, "グロウできない")) r |= 1u << 4;
  return r;
}

}  // namespace

CardProps props_from_text(const std::string& t, const std::function<std::string(uint32_t slot)>& desc) {
  CardProps p;
  if (has(t, "あなたのトラッシュ")) p.flags |= kPropOwnTrash;
  if (has(t, "対戦相手のシグニ")) p.flags |= kPropOppSigni;
  if (has(t, "【起】《ダウン》")) p.flags |= kPropDownIgnition;
  p.flags |= restrictions(t) << kPropRestrictShift;
  if (has(t, "【チーム】") || has(t, "【ドリームチーム】")) p.flags |= kPropTeamIcon;
  const std::vector<std::string> lines = ability_lines(t);
  for (size_t i = 0; i < lines.size() && i < 15; ++i) {
    if (has(lines[i], "《ダウン》")) p.down_cost |= static_cast<uint16_t>(1u << i);
    if (has(lines[i], "このキーを場から")) p.key_leave |= static_cast<uint16_t>(1u << i);
  }
  for (uint32_t slot = 0; slot < 32; ++slot) {
    const std::string s = desc ? desc(slot) : std::string();
    if (s.empty()) continue;
    int sc = 0;
    for (const ArtsClause& c : parse_arts(s).clauses) sc += c.kind == ArtsClause::Clear ? 3 : c.kind == ArtsClause::Minus ? 2 : 1;
    p.mode_score[slot] = static_cast<int8_t>(sc > 127 ? 127 : sc);
  }
  p.arts = parse_arts(t);
  return p;
}

std::string encode_arts(const ArtsProfile& p) {
  if (p.clauses.empty() && !p.modal && !p.variable && !p.idle_on_own_turn && !p.grow_skip_level) return {};
  std::ostringstream o;
  // 머리 칸 끝에 덧붙인다(2026-12-14 needs_targets·grow_skip_level. 예전 해석기는 앞의 셋만 읽는다)
  o << (p.modal ? 1 : 0) << ' ' << (p.variable ? 1 : 0) << ' ' << (p.idle_on_own_turn ? 1 : 0) << ' ' << (p.needs_targets ? 1 : 0) << ' '
    << p.grow_skip_level;
  for (const ArtsClause& c : p.clauses)
    o << '|' << static_cast<int>(c.kind) << ',' << c.count << ',' << c.minus << ',' << c.level_sum << ',' << c.max_power << ',' << c.min_power;
  return o.str();
}

ArtsProfile decode_arts(const std::string& s) {
  ArtsProfile p;
  if (s.empty()) return p;
  std::istringstream in(s);
  std::string head;
  std::getline(in, head, '|');
  int m = 0, v = 0, i = 0, t = 0, g = 0;
  std::istringstream h(head);
  h >> m >> v >> i >> t >> g;
  p.needs_targets = t != 0;
  p.grow_skip_level = g;
  p.modal = m != 0;
  p.variable = v != 0;
  p.idle_on_own_turn = i != 0;
  for (std::string part; std::getline(in, part, '|');) {
    int f[6] = {};
    char* q = part.data();
    for (int k = 0; k < 6; ++k) {
      f[k] = static_cast<int>(std::strtol(q, &q, 10));
      if (*q == ',') ++q;
    }
    ArtsClause c;
    c.kind = static_cast<ArtsClause::Kind>(f[0]);
    c.count = f[1];
    c.minus = f[2];
    c.level_sum = f[3];
    c.max_power = f[4];
    c.min_power = f[5];
    p.clauses.push_back(c);
  }
  return p;
}

std::string encode_modes(const int8_t (&score)[32]) {
  std::string out;
  for (int i = 0; i < 32; ++i)
    if (score[i]) out += (out.empty() ? "" : ",") + std::to_string(i) + ":" + std::to_string(score[i]);
  return out;
}

void decode_modes(const std::string& s, int8_t (&score)[32]) {
  for (auto& x : score) x = 0;
  const char* q = s.c_str();
  while (*q) {
    char* e = nullptr;
    const long slot = std::strtol(q, &e, 10);
    if (*e != ':') break;
    const long v = std::strtol(e + 1, &e, 10);
    if (slot >= 0 && slot < 32) score[slot] = static_cast<int8_t>(v);
    q = *e == ',' ? e + 1 : e;
    if (!*e) break;
  }
}

}  // namespace wxai_impl
