// 모든 카드의 모든 능력을 조건과 상관없이 한 번씩 처리해 본다: 자동 대전이 좀처럼 닿지 않는 능력(특정 조건·부여된 능력·둘째 모드)의 스크립트 오류 찾기.
// 억지로 발동시키므로 결과가 룰에 맞는지는 보지 않는다. 없는 함수·틀린 인자처럼 어떤 상황에서도 오류인 것만 센다
#include <cstdlib>
#include <map>
#include <set>
#include <string>

#include "duel.h"
#include "effect.h"
#include "fixture.h"
#include "test.h"

namespace {

constexpr wx::Cid kSigni = 900001, kLrig = 900002, kArts = 900003, kSpell = 900004, kAssist = 900005;
constexpr uint32_t kFired = wx::EFFECT_TYPE_TRIGGER_F | wx::EFFECT_TYPE_TRIGGER_O | wx::EFFECT_TYPE_IGNITION | wx::EFFECT_TYPE_ACTIVATE |
                            wx::EFFECT_TYPE_LIFEBURST | wx::EFFECT_TYPE_TRAP;

// 웬만한 필터에 걸리는 카드들: 모든 클래스의 시그니, 모든 타입의 루리그
struct Props {
  std::vector<uint32_t> classes, lrigs;
};
const Props& props() {
  static const Props p = [] {
    Props out;
    std::set<uint32_t> classes, lrigs;
    for (const wx::Cid cid : wxtest::Fixture::db().all_cids()) {
      wx::CardData d;
      if (!wxtest::Fixture::db().read(cid, d)) continue;
      classes.insert(d.classes.begin(), d.classes.end());
      lrigs.insert(d.lrig_types.begin(), d.lrig_types.end());
      lrigs.insert(d.limit_cond.begin(), d.limit_cond.end());
    }
    out.classes.assign(classes.begin(), classes.end());
    out.lrigs.assign(lrigs.begin(), lrigs.end());
    return out;
  }();
  return p;
}

struct Smoke {
  wxtest::Fixture f;
  wx::CardIdx card = wx::kNoCard;
  std::set<wx::EffectId> seen;

  void answer(int variant) {
    const wx::Request r = *f.d().request();
    if (r.type == wx::ReqType::SelectAction) {
      f.session->respond(f.pass(r));
      return;
    }
    if (r.type == wx::ReqType::YesNo) {
      f.session->respond(wx::Response{{1}});
      return;
    }
    const size_t n = r.options.size(), lo = r.min, hi = std::min<size_t>(r.max, n);
    if (n) {
      const size_t want = std::clamp<size_t>(variant == 2 ? hi : 1, lo, hi);
      wx::Response res;
      for (size_t i = 0; i < want; ++i) res.picks.push_back(r.options[(static_cast<size_t>(variant) + i) % n]);
      if (f.session->respond(std::move(res))) return;
    }
    f.session->respond(f.pass(r));
  }

  bool setup(wx::Cid cid, const wx::CardData& data, int variant) {
    f.use_db = true;
    for (wx::Cid c : {kSigni, kLrig, kArts, kSpell, kAssist}) {
      wx::CardData d;
      d.cid = c;
      d.color = 31;
      d.level = 3 - variant;  // 판마다 다른 시그니: 레벨 3·2·1, 파워 8000·5000·2000
      d.timing = 7;
      d.type = c == kSigni ? wx::TYPE_SIGNI : c == kLrig ? wx::TYPE_LRIG : c == kArts ? wx::TYPE_ARTS : c == kSpell ? wx::TYPE_SPELL : wx::TYPE_ASSIST_LRIG;
      if (c == kSigni) d.power = 8000 - 3000 * variant, d.classes = props().classes, d.life_burst = true;
      if (c == kLrig || c == kAssist) d.level = 5, d.limit = 99, d.lrig_types = props().lrigs;
      f.cards[c] = d;
    }
    f.start(1);
    for (wx::PlayerId p : {wx::PlayerId{0}, wx::PlayerId{1}}) {
      const wx::CardIdx center = f.put(kLrig, p, "lrig_center");
      for (int i = 0; i < 6; ++i) {
        const wx::CardIdx under = f.put(kLrig, p, "lrig_deck");
        f.session->command([=](wx::Duel& d) { d.state.put_under(under, center); });
      }
      for (const char* z : {"lrig_assist_left", "lrig_assist_right"}) f.put(kAssist, p, z);
      for (const char* z : {"signi_left", "signi_center", "signi_right"}) f.put(kSigni, p, z);
      f.fill(kSigni, p, "main_deck", 25);
      f.fill(kSigni, p, "life_cloth", 6);
      for (const char* z : {"hand", "trash", "ena"}) {
        f.fill(kSigni, p, z, 8);
        f.fill(kSpell, p, z, 2);
      }
      f.fill(kArts, p, "lrig_trash", 5);
      f.fill(kArts, p, "lrig_deck", 2);
      f.session->command([=](wx::Duel& d) { d.gain_coin(p, 5); });
    }
    const uint32_t t = data.type;
    const char* zone = t & (wx::TYPE_SIGNI | wx::TYPE_RESONA) ? "signi_center"
                       : t & wx::TYPE_ASSIST_LRIG             ? "lrig_assist_left"
                       : t & wx::TYPE_LRIG                    ? "lrig_center"
                       : t & wx::TYPE_KEY                     ? "key"
                                                              : "check";
    if (zone != std::string("check") && zone != std::string("key")) {  // 자리를 비운다
      const wx::ZoneId from = f.zone(0, zone), to = f.zone(0, t & (wx::TYPE_SIGNI | wx::TYPE_RESONA) ? "trash" : "lrig_trash");
      f.session->command([=](wx::Duel& d) {
        for (const wx::CardIdx c : std::vector<wx::CardIdx>(d.state.zones.get(from).cards)) d.move_card(c, to, wx::REASON_RULE, 0);
      });
    }
    // 손에서 놓은 것으로 한다(「있던 존」을 묻는 능력이 있다). 놓일 때의 【出】은 안 낸다: 하나씩 따로 발동시킨다
    card = f.put(cid, 0, "hand");
    {
      const wx::ZoneId to = f.zone(0, zone);
      const wx::CardIdx c = card;
      f.session->command([=](wx::Duel& d) { d.no_play_trigger = true, d.move_card(c, to, wx::REASON_RULE, 0), d.no_play_trigger = false; });
    }
    if (t & wx::TYPE_LRIG)
      for (int i = 0; i < 6; ++i) {
        const wx::CardIdx under = f.put(kLrig, 0, "lrig_deck"), host = card;
        f.session->command([=](wx::Duel& d) { d.state.put_under(under, host); });
      }
    f.d().test_begin(0, wx::PHASE_MAIN);
    return f.until(wx::HINT_MAIN, 60);
  }

  // 아직 안 해 본 능력. own이면 그 카드에 인쇄된 것, 아니면 처리하면서 새로 생긴 것(부여된 능력 등)
  std::vector<wx::EffectId> fresh(bool own) {
    std::vector<wx::EffectId> out;
    f.d().effects.for_each([&](wx::Effect& e) {
      if (!e.operation_ref || e.handler == wx::kNoCard || !(e.type & kFired) || seen.count(e.id)) return;
      if (own && e.handler != card) return;
      out.push_back(e.id);
    });
    return out;
  }
  void mark() {
    f.d().effects.for_each([&](wx::Effect& e) { seen.insert(e.id); });
  }

  void fire(wx::EffectId id, int variant) {
    if (!f.d().request()) return;
    if (!f.session->command([=](wx::Duel& d) { return d.test_fire(id, 0); })) return;
    for (int i = 0; i < 40; ++i) {
      answer(variant);
      if (f.d().process() == wx::Duel::Result::End || !f.d().request()) return;
      if (i > 0 && f.d().request()->type == wx::ReqType::SelectAction) return;
    }
  }
};

// 억지로 발동시켜서 생기는 오류는 뺀다(그 능력에 있어야 할 카드·이벤트가 없다: nil을 색인하거나 nil 카드를 넘긴 것)
bool real_error(const std::string& m) {
  for (const char* s : {"attempt to call", "number expected", "table expected", "string expected", "function expected", "userdata"})
    if (m.find(s) != std::string::npos) return true;
  return false;
}

}  // namespace

TEST_CASE("smoke: 모든 카드의 능력을 한 번씩 처리해도 스크립트 오류가 없다", "사용자 제보 2026-12-16: WXEX1-63·WX26-P2-007") {
  // 평소에는 카드마다 고르는 방식 하나만(1분쯤). 환경 변수 WX_SMOKE=cid면 그 카드만, WX_SMOKE=all이면 셋 다, 걸러 낸 오류까지 찍는다
  const char* only = std::getenv("WX_SMOKE");
  std::map<std::string, std::set<wx::Cid>> found;
  int fired = 0;
  for (const wx::Cid cid : wxtest::Fixture::db().all_cids()) {
    if (only && std::atoi(only) && std::strtoul(only, nullptr, 10) != cid) continue;
    wx::CardData data;
    std::string code;
    if (!wxtest::Fixture::db().read(cid, data) || !wxtest::Fixture::db().read_script("c" + std::to_string(cid) + ".lua", code)) continue;
    size_t n = 1;
    for (size_t k = 0; k < n; ++k)
      for (int variant = 0; variant < 3; ++variant) {
        if (!only && variant != static_cast<int>(cid % 3)) continue;
        Smoke s;
        if (!s.setup(cid, data, variant)) break;
        const auto own = s.fresh(true);
        n = own.size();
        if (k >= n) break;
        s.mark();
        s.fire(own[k], variant);
        ++fired;
        if (!s.f.d().request()) goto logs;
        for (int depth = 0; depth < 2; ++depth) {  // 그 처리로 생긴 능력도
          const auto more = s.fresh(false);
          s.mark();
          for (size_t i = 0; i < more.size() && i < 4; ++i) s.fire(more[i], variant);
        }
      logs:
        for (const auto& m : s.f.logs) found[m].insert(cid);
      }
  }
  int bad = 0;
  for (const auto& [m, cids] : found) {
    if (!real_error(m) && !only) continue;
    ++bad;
    std::printf("    c%u%s: %s\n", static_cast<unsigned>(*cids.begin()), cids.size() > 1 ? " 외" : "", m.c_str());
  }
  std::printf("    처리한 능력 %d\n", fired);
  CHECK(bad == 0);
}
