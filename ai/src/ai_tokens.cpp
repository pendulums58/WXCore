#include "ai_tokens.h"

#include <algorithm>
#include <cstring>
#include <unordered_map>

namespace wxai_impl {

namespace {

constexpr uint16_t kNoZone = 0xFFFF;

Token blank(uint8_t type) {
  Token t;
  std::memset(&t, 0, sizeof t);
  t.type = type;
  return t;
}

int slot_of(const wxframe::ZoneMeta* z) {
  if (!z || z->front == kNoZone) return -1;  // 시그니 존만 정면이 있다
  return z->name == "signi_left" ? 0 : z->name == "signi_center" ? 1 : z->name == "signi_right" ? 2 : -1;
}

const wxframe::ZoneMeta* zone_meta(const wxframe::FieldModel& f, uint16_t id) {
  return id < f.zones().size() ? &f.zones()[id] : nullptr;
}

// 카드 몫. c가 없으면(핸들 0 등) 그대로 둔다
void card_part(const wxframe::FieldModel& f, const wx_card_info* c, uint8_t me, const StaticFn& st, Token& t) {
  if (!c) return;
  float* x = t.f;
  const wxframe::ZoneMeta* z = zone_meta(f, c->zone);
  x[tf::kKnown] = c->known ? 1.0f : 0.0f;
  x[tf::kMine] = c->controller == me ? 1.0f : 0.0f;
  if (z && z->kind < 16) x[tf::kZone + z->kind] = 1;
  if (const int s = slot_of(z); s >= 0) {
    x[tf::kSlot + s] = 1;
    x[tf::kFrontOpen] = f.zone(z->front).empty() ? 1.0f : 0.0f;  // 정면은 존 링크(core/src/zone.cpp link_front)
  }
  if (!c->known || !c->cid) return;
  t.cid = c->cid;
  for (int b = 0; b < 12; ++b) x[tf::kType + b] = static_cast<float>((c->type >> b) & 1);
  for (int b = 0; b < 5; ++b) x[tf::kColor + b] = static_cast<float>((c->color >> b) & 1);
  x[tf::kColor + 5] = c->color == 0 ? 1.0f : 0.0f;
  x[tf::kLevel] = static_cast<float>(c->level) / 5;
  x[tf::kLimit] = static_cast<float>(c->limit) / 12;
  x[tf::kPower] = static_cast<float>(c->power) / 20000;
  for (int b = 0; b < 9; ++b) x[tf::kKeyword + b] = static_cast<float>((c->keywords >> b) & 1);
  x[tf::kDown] = c->flags & 1 ? 1.0f : 0.0f;
  x[tf::kFrozen] = c->flags & 2 ? 1.0f : 0.0f;
  x[tf::kDrive] = c->flags & 16 ? 1.0f : 0.0f;
  x[tf::kAwake] = c->flags & 128 ? 1.0f : 0.0f;
  x[tf::kHosted] = c->host ? 1.0f : 0.0f;
  x[tf::kUnder] = static_cast<float>(c->n_under) / 5;
  x[tf::kAttached] = static_cast<float>(c->n_attached) / 3;
  x[tf::kGranted] = static_cast<float>(f.granted(c->handle).size()) / 3;
  x[tf::kFaceUp] = c->face_up ? 1.0f : 0.0f;
  const CardStatic& s = st(c->cid);
  x[tf::kCost] = static_cast<float>(s.cost.size()) / 5;
  x[tf::kGuard] = s.guard ? 1.0f : 0.0f;
  x[tf::kBurst] = s.life_burst ? 1.0f : 0.0f;
}

size_t count_in(const wxframe::FieldModel& f, uint8_t owner, const char* name) {
  for (const auto& z : f.zones())
    if (z.owner == owner && z.name == name) return f.zone(z.id).size();
  return 0;
}

}  // namespace

void build_tokens(const wxframe::FieldModel& f, const Request& r, uint8_t me, const StaticFn& st, const std::vector<uint32_t>& deck,
                  const std::vector<uint8_t>& picked, const std::vector<uint8_t>& blocked, std::vector<Token>& out) {
  out.clear();
  const uint8_t opp = 1 - me;
  // 판
  {
    Token t = blank(WXAI_TOKEN_GAME);
    float* x = t.f;
    const wx_game_info& g = f.game();
    x[0] = static_cast<float>(g.turn_count) / 20;
    x[1] = g.turn_player == me ? 1.0f : 0.0f;
    for (int b = 0; b < 7; ++b) x[2 + b] = static_cast<float>((g.phase >> b) & 1);
    const char* zones[] = {"main_deck", "life_cloth", "hand", "ena", "trash", "lrig_deck", "lrig_trash", "exclude"};
    const float scale[] = {40, 7, 10, 10, 20, 10, 10, 10};
    for (int side = 0; side < 2; ++side) {
      const uint8_t p = side == 0 ? me : opp;
      float* y = x + 9 + side * 14;
      for (int i = 0; i < 8; ++i) y[i] = static_cast<float>(count_in(f, p, zones[i])) / scale[i];
      const wx_player_info& pi = f.player(p);
      y[8] = static_cast<float>(pi.coins) / 5;
      y[9] = static_cast<float>(pi.refreshes_this_turn);
      y[10] = static_cast<float>(pi.hand_limit) / 10;
      y[11] = static_cast<float>(f.barrier(p, 0)) / 3;
      y[12] = static_cast<float>(f.barrier(p, 1)) / 3;
      y[13] = static_cast<float>(f.bonds(p).size()) / 3;
    }
    out.push_back(t);
  }
  // 요청
  {
    Token t = blank(WXAI_TOKEN_REQUEST);
    float* x = t.f;
    if (r.type < 4) x[r.type] = 1;
    x[4] = static_cast<float>(std::min<uint32_t>(r.min, 40)) / 5;
    x[5] = static_cast<float>(std::min<uint32_t>(r.max, 40)) / 5;
    x[6] = static_cast<float>(token_options(r)) / 20;
    x[7] = r.cancelable ? 1.0f : 0.0f;
    size_t n_picked = 0;
    for (uint8_t b : picked) n_picked += b != 0;
    x[8] = static_cast<float>(n_picked) / 5;
    if (const wx_card_info* c = r.source ? f.card(r.source) : nullptr) t.cid = c->known ? c->cid : 0;
    t.desc = r.source_desc;
    t.aux = r.hint;
    out.push_back(t);
  }
  // 카드: 이 뷰가 아는 카드만(모르는 패·덱·라이프는 판 토큰의 장수로)
  auto add_card = [&](uint32_t h) {
    const wx_card_info* c = f.card(h);
    if (!c || !c->known || !c->cid) return;
    Token t = blank(WXAI_TOKEN_CARD);
    card_part(f, c, me, st, t);
    out.push_back(t);
  };
  // 남은 덱을 세려고 본 내 카드도 센다(덱 리스트 순서대로 토큰을 내서 결정론)
  std::unordered_map<uint32_t, int> left;
  for (uint32_t cid : deck) ++left[cid];
  auto seen = [&](uint32_t h) {
    const wx_card_info* c = f.card(h);
    if (c && c->known && c->owner == me)
      if (auto it = left.find(c->cid); it != left.end()) --it->second;
  };
  for (const auto& z : f.zones()) {
    if (z.kind == 0 /* 덱 */ || z.kind == 1 /* 라이프 */) continue;
    const bool show = z.owner <= 1;
    for (uint32_t h : f.zone(z.id)) {
      if (show) add_card(h);
      seen(h);
      for (bool attached : {false, true})
        for (uint32_t u : f.hosted(h, attached)) {
          if (show) add_card(u);
          seen(u);
        }
    }
    for (uint32_t h : {f.trap(z.id), f.seed(z.id), f.magicbox(z.id)})
      if (h) {
        if (show) add_card(h);
        seen(h);
      }
  }
  // 남은 덱: 덱 리스트에서 처음 나온 순서로 한 종류씩
  for (uint32_t cid : deck) {
    auto it = left.find(cid);
    if (it == left.end()) continue;
    if (it->second > 0) {
      Token t = blank(WXAI_TOKEN_DECK);
      t.cid = cid;
      float* x = t.f;
      x[tf::kKnown] = 1;
      x[tf::kMine] = 1;
      x[tf::kZone + 0] = 1;  // 덱
      const CardStatic& s = st(cid);
      for (int b = 0; b < 12; ++b) x[tf::kType + b] = static_cast<float>((s.type >> b) & 1);
      for (int b = 0; b < 5; ++b) x[tf::kColor + b] = static_cast<float>((s.color >> b) & 1);
      x[tf::kColor + 5] = s.color == 0 ? 1.0f : 0.0f;
      x[tf::kLevel] = static_cast<float>(s.level) / 5;
      x[tf::kLimit] = static_cast<float>(s.limit) / 12;
      x[tf::kPower] = static_cast<float>(s.power) / 20000;
      x[tf::kCost] = static_cast<float>(s.cost.size()) / 5;
      x[tf::kGuard] = s.guard ? 1.0f : 0.0f;
      x[tf::kBurst] = s.life_burst ? 1.0f : 0.0f;
      x[tf::kDeckLeft] = static_cast<float>(it->second) / 4;
      out.push_back(t);
    }
    left.erase(it);
  }
  // 후보
  const size_t n = token_options(r);
  for (size_t i = 0; i < n; ++i) {
    Token t = blank(WXAI_TOKEN_OPTION);
    float* x = t.f;
    if (r.type == WX_REQ_YES_NO) {
      card_part(f, r.source ? f.card(r.source) : nullptr, me, st, t);
      t.aux = r.type << 8 | static_cast<uint32_t>(i);
      t.desc = r.source_desc;
    } else {
      const Option& o = r.options[i];
      const wx_card_info* c = o.handle ? f.card(o.handle) : nullptr;
      card_part(f, c, me, st, t);
      t.cid = table_cid(o, t.cid);
      t.desc = o.desc;
      t.aux = r.type << 8 | (r.type == WX_REQ_SELECT_ACTION ? o.kind : std::min<uint32_t>(o.value, 255));
      x[tf::kValue] = static_cast<float>(std::min<uint32_t>(o.value, 100)) / 10;
      if (r.type == WX_REQ_SELECT_ACTION) {
        const wxframe::ZoneMeta* z = zone_meta(f, o.zone);
        if (const int s = slot_of(z); s >= 0) x[tf::kToSlot + s] = 1;
        x[tf::kToMine] = z && z->owner == me ? 1.0f : 0.0f;
      }
    }
    x[tf::kPicked] = i < picked.size() && picked[i] ? 1.0f : 0.0f;
    x[tf::kBlocked] = i < blocked.size() && blocked[i] ? 1.0f : 0.0f;
    out.push_back(t);
  }
  Token stop = blank(WXAI_TOKEN_STOP);
  stop.aux = r.type;
  out.push_back(stop);
}

}  // namespace wxai_impl
