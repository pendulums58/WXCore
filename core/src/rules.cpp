// 룰 처리 11종(용어집: ルール処理). 한 번 훑을 때 해당하는 것을 모두 처리하고,
// 하나라도 처리했으면 true를 돌려준다. resolve()가 false가 될 때까지 반복한다.
#include <algorithm>

#include "duel.h"
#include "wx_api.h"

namespace wx {

namespace {
Request pick_one(PlayerId p, uint32_t hint, const std::vector<CardIdx>& cands) {
  Request r;
  r.type = ReqType::SelectCards;
  r.player = p;
  r.hint = hint;
  r.options.assign(cands.begin(), cands.end());
  r.min = r.max = 1;
  return r;
}
}  // namespace

Task<bool> Duel::rule_processing() {
  bool any = false;
  check_power();  // 「パワーが０以下になったとき」: 바니시되기 전에(계속 효과로 0이 된 것도)
  const PlayerId order[2] = {turn_player, opponent(turn_player)};
  // 「ゲームに敗北する」(PR-422). 「敗北しない」가 우선한다
  if (lose_request != kNoPlayer) {
    const PlayerId p = std::exchange(lose_request, kNoPlayer);
    if (!player_affected(p, EFFECT_CANNOT_LOSE)) throw GameEnd{opponent(p)};
  }

  // 「パワーがN以上になったとき」: 미만이었다가 이상이 되면 트리거(EFFECT_POWER_WATCH)
  if (effects.seen(EFFECT_POWER_WATCH)) {
    std::unordered_map<ObjId, bool> now;
    for (PlayerId p : order)
      for (ZoneId z : state.zones.in_group(p, ZG_FIELD))
        for (CardIdx c : state.zones.get(z).cards) {
          if (!(location_of(c) & LOCATION_SZONE)) continue;
          for (Effect* e : affecting(c, EFFECT_POWER_WATCH)) {
            const ObjId oid = state.cards.get(c).oid;
            const bool reached = power_of(c) >= e->value;
            now[oid] = reached;
            if (reached && !power_reached_[oid]) {
              Event ev;
              ev.code = EVENT_POWER_REACHED;
              ev.cards = {c};
              ev.player = state.cards.get(c).controller;
              raise(ev);
            }
          }
        }
    power_reached_ = std::move(now);
  }

  // 「…を得たとき」: 장의 시그니가 그 키워드를 얻은 수(자기 인쇄 능력은 빼고)가 늘면 그만큼 EVENT_KEYWORD_GAINED + 코드.
  // 장에 새로 나오면서 【常】으로 갖게 된 것도 얻은 것이다(용어집: 能力を新たに得られない 「新たに出たシグニ…にも能力を与える」). 하나의 효과로 둘을 얻으면 각각(WXDi-P04-035 FAQ 1)
  {
    static constexpr uint32_t kWatched[] = {EFFECT_ASSASSIN, EFFECT_LANCER, EFFECT_DOUBLE_CRUSH};
    bool watch = false;
    for (uint32_t k : kWatched) watch |= effects.seen(EVENT_KEYWORD_GAINED + k);
    if (watch) {
      std::map<std::pair<ObjId, uint32_t>, uint32_t> now;
      for (PlayerId p : order)
        for (ZoneId z : state.zones.in_group(p, ZG_FIELD))
          for (CardIdx c : state.zones.get(z).cards) {
            if (!(location_of(c) & LOCATION_SZONE) || !(type_of(c) & TYPE_SIGNI)) continue;
            const ObjId oid = state.cards.get(c).oid;
            for (uint32_t k : kWatched) {
              if (!effects.seen(EVENT_KEYWORD_GAINED + k)) continue;
              uint32_t n = 0;
              if (has_keyword(c, k))
                for (Effect* e : affecting(c, k)) n += !(e->printed && e->handler == c);
              now[{oid, k}] = n;
              const auto it = keyword_gained_.find({oid, k});
              for (uint32_t i = !keyword_watch_on_ ? n : it == keyword_gained_.end() ? 0 : it->second; i < n; ++i) {
                Event ev;
                ev.code = EVENT_KEYWORD_GAINED + k;
                ev.cards = {c};
                ev.player = state.cards.get(c).controller;
                raise(ev);
              }
            }
          }
      keyword_gained_ = std::move(now);
      keyword_watch_on_ = true;
    }
  }

  // 장의 시그니(시그니 존 + 치어 존)
  auto field_signi = [&](PlayerId p, bool include_cheer) {
    std::vector<CardIdx> out;
    for (ZoneId z : state.zones.in_group(p, ZG_FIELD)) {
      const ZoneKind k = state.zones.get(z).kind;
      if (k != ZoneKind::Signi && !(include_cheer && k == ZoneKind::Cheer)) continue;
      if (CardIdx c = occupant(z); c != kNoCard && state.cards.get(c).face_up) out.push_back(c);
    }
    return out;
  };
  auto zone_of = [&](CardIdx c, ZoneKind k) { return state.zones.find(state.cards.get(c).owner, k); };

  // 1. 파워 0 이하 → 바니시(동시)
  {
    std::vector<CardIdx> dead;
    for (PlayerId p : order)
      for (CardIdx c : field_signi(p, true))
        if ((type_of(c) & TYPE_SIGNI) && power_raw(c) <= 0) dead.push_back(c);
    // 대체(チャーム 등)를 먼저 다 정하고 나머지를 같이 바니시한다. 대체해도 파워가 그대로면 다음 룰 처리에서 바니시된다(WD22-020 FAQ)
    std::vector<CardIdx> gone;
    for (CardIdx c : dead) {
      if (co_await replace_banish(c, REASON_RULE)) {
        any = true;
      } else if (co_await ask_leave_guard(c, false)) {  // 떠나는 곳만 바뀐다: 바니시는 한 것(용어집: ランサー 例２)
        banish(c, REASON_RULE, kNoPlayer, kNoEffect, kNoCard, false, true);
        any = true;
      } else {
        gone.push_back(c);
      }
    }
    for (CardIdx c : gone) co_await choose_redirect(c, LOCATION_ENA, REASON_RULE | REASON_BANISH, kNoPlayer);
    for (CardIdx c : gone) any |= banish(c, REASON_RULE, kNoPlayer);
  }

  // 「シグニを１体しか場に出すことができない」: 넘으면 턴 플레이어부터 골라 함께 트래시(WX04-005 FAQ 1)
  if (effects.seen(EFFECT_SIGNI_LIMIT)) {
    std::vector<CardIdx> drop;
    for (PlayerId p : order) {
      const auto list = field_signi(p, false);
      const int32_t lim = signi_limit(p);
      if (static_cast<int32_t>(list.size()) <= lim) continue;
      const uint32_t n = static_cast<uint32_t>(list.size() - lim);
      Request r = pick_one(p, HINT_RULE_TRASH, list);
      r.min = r.max = n;
      Response res = co_await ask(std::move(r));
      drop.insert(drop.end(), res.picks.begin(), res.picks.end());
    }
    for (CardIdx c : drop)
      if (!co_await ask_leave_guard(c, false)) move_card(c, zone_of(c, ZoneKind::Trash), REASON_RULE, kNoPlayer);
    any |= !drop.empty();
  }

  // 2. 레벨·리미트 초과 → 1체씩 골라 트래시. 순서: A 레벨 초과 → B 레벨이 바뀐 시그니 → C 그 외
  //    치어 존 시그니는 레벨만 본다(용어집: チアゾーン 3)
  for (PlayerId p : order) {
    const CardIdx center = center_lrig(p);
    if (center == kNoCard) continue;
    for (;;) {
      const int32_t lv = level_of(center);
      std::vector<CardIdx> a, b, c;
      for (CardIdx s : field_signi(p, true))
        if (level_of(s) > lv) a.push_back(s);
      int32_t sum = 0;
      const auto zone_signi = field_signi(p, false);
      for (CardIdx s : zone_signi) sum += limit_cost_of(s);
      const bool over_limit = sum > total_limit(p);
      if (a.empty() && !over_limit) break;
      std::vector<CardIdx> cands = a;
      if (cands.empty()) {
        for (CardIdx s : zone_signi) {
          auto it = last_levels_.find(state.cards.get(s).oid);
          (it != last_levels_.end() && it->second != level_of(s) ? b : c).push_back(s);
        }
        cands = b.empty() ? c : b;
      }
      // 리미트가 음수(「リミットを－２」)여도 트래시에 둘 시그니가 없으면 끝(WXDi-P13-029)
      if (cands.empty()) break;
      CardIdx pick = cands.front();
      if (cands.size() > 1) {
        Response r = co_await ask(pick_one(p, HINT_RULE_TRASH, cands));
        pick = r.picks[0];
      }
      if (!co_await ask_leave_guard(pick, false)) move_card(pick, zone_of(pick, ZoneKind::Trash), REASON_RULE, kNoPlayer);
      any = true;
    }
  }

  // 3·11. 장을 떠난 시그니에 붙어 있던 카드·아래 카드 → 트래시, 【ソウル】(루리그) → 루리그 트래시
  for (ZoneId z = 0; z < state.zones.size(); ++z) {
    const auto left = state.zones.get(z).leftovers;
    for (CardIdx c : left) {
      const bool lrig = data(state.cards.get(c).cid).type & (TYPE_LRIG | TYPE_ASSIST_LRIG);
      move_card(c, zone_of(c, lrig ? ZoneKind::LrigTrash : ZoneKind::Trash), REASON_RULE, kNoPlayer);
      // 카드가 기록한 존과 이 목록의 존이 어긋나 있으면 이동해도 이 목록에서 안 빠져 끝없이 반복됐다(AI 학습 검증 판
      // WDK17_alfou 대 WDK14_tawil, 【アクセ】가 붙은 グラシュ를 에나로 보냈을 때). 치운 카드는 여기서 뺀다
      auto& still = state.zones.get(z).leftovers;
      still.erase(std::remove(still.begin(), still.end(), c), still.end());
      any = true;
    }
  }

  // 4. 크러시된 카드: 버스트 아이콘이 있으면 발동 여부를 고른다. 아니면 에나 존으로
  {
    const auto list = std::exchange(crushed_, {});
    for (CardIdx c : list) {
      const Card& card = state.cards.get(c);
      if (card.zone == kNoZone || state.zones.get(card.zone).kind != ZoneKind::Check) continue;
      // 원래 라이프 버스트(kNoEffect)와 얻은 라이프 버스트들. 각각 발동할지 고른다
      std::vector<EffectId> sources;
      bool silent = std::erase(no_burst_, c) > 0;
      // SetTarget이 있는 EFFECT_NO_BURST(라이프의 주인에): 발동할 때 그 카드를 본다(「…共通する色を持たない対戦相手のカードのライフバーストは発動しない」 WX25-P3-003 FAQ 3)
      if (!silent && effects.seen(EFFECT_NO_BURST))
        for (Effect* e : player_effects(card.owner, EFFECT_NO_BURST))
          if (e->target_ref && call_filter(e->target_ref, e->id, c)) silent = true;
      if (data(card.cid).life_burst && !silent) sources.push_back(kNoEffect);
      for (Effect* g : player_effects(card.owner, EFFECT_GRANT_LIFEBURST))
        // SetTarget이 있으면 그 카드만(「＜水獣＞のカードは」, WXEX1-11)
        if (!silent && g->label_effect != kNoEffect && (!data(card.cid).life_burst || g->value == 1) &&
            (!g->target_ref || call_filter(g->target_ref, g->id, c)))
          sources.push_back(g->label_effect);
      bool fired = false;
      for (const EffectId proto : sources) {
        Request r;
        r.type = ReqType::YesNo;
        r.player = card.owner;
        r.hint = HINT_LIFEBURST;
        r.options = {0, 1};
        r.source = c;
        r.source_desc = proto ? desc_of(proto) : lb_desc(c);
        Response res = co_await ask(std::move(r));
        if (res.picks[0] != 1) continue;
        // 「対戦相手がそのカードのライフバーストを使用することを選んだ場合、《無》《無》を支払ってもよい。そうした場合、発動しない」(WXDi-P06-001)
        if (auto v = burst_veto_.find(c); v != burst_veto_.end()) {
          const auto [vp, vcost] = v->second;
          burst_veto_.erase(v);
          if (can_pay(vp, vcost)) {
            Request q;
            q.type = ReqType::YesNo;
            q.player = vp;
            q.hint = HINT_SCRIPT;
            q.options = {0, 1};
            q.source = c;
            if ((co_await ask(std::move(q))).picks[0] == 1) {
              co_await pay_by_effect(vp, vcost);
              break;
            }
          }
        }
        fired = true;
        Pending t;
        t.handler = c;
        t.player = card.owner;
        t.burst_card = c;
        t.event.code = EVENT_CRUSHED;
        t.event.cards = {c};
        t.event.player = card.owner;
        if (!proto)
          effects.for_each([&](Effect& e) {
            if (e.handler == c && (e.type & EFFECT_TYPE_LIFEBURST) && t.effect == kNoEffect) t.effect = e.id;
          });
        if (proto) {  // 얻은 라이프 버스트: 원형을 그 카드의 능력으로 복제한다
          const Effect tmpl = *effects.get(proto);
          t.effect = effects.create();
          Effect& n = *effects.get(t.effect);
          n = tmpl;
          n.id = t.effect;
          n.handler = c;
          n.owner_player = card.owner;
        }
        // 「代わりに二度発動する」: 발동할 때마다 EVENT_LIFEBURST도 난다(WD23-020 FAQ 8)
        Effect* twice = player_effect(card.owner, EFFECT_DOUBLE_BURST);
        const int times = twice ? 2 : 1;
        // 「このターン、次に…ライフバーストが発動する場合」(WXDi-P12-035): 한 번 쓰면 사라진다
        if (twice && (twice->property & EFFECT_FLAG_NEXT_USE)) delete_effect(twice->id);
        for (int k = 0; k < times; ++k) {
          pending_[card.owner].push_back(t);
          Event lb;
          lb.code = EVENT_LIFEBURST;
          lb.cards = {c};
          lb.player = card.owner;
          raise(lb);
        }
      }
      if (!fired) crushed_to_ena(c);
      any = true;
    }
  }

  // 5. 메인 덱 0장 → 리프레시(지연된 룰 처리). 턴 플레이어의 그 턴 2번째면 턴 종료(용어집: リフレッシュ)
  for (PlayerId p : order) {
    const ZoneId deck = state.zones.find(p, ZoneKind::MainDeck);
    const ZoneId trash = state.zones.find(p, ZoneKind::Trash);
    if (!state.zones.get(deck).cards.empty() || state.zones.get(trash).cards.empty()) continue;
    if (player_affected(p, EFFECT_NO_REFRESH)) continue;  // 덱 0장으로 계속(WX25-P3-028 FAQ 1)
    for (CardIdx c : std::vector<CardIdx>(state.zones.get(trash).cards)) state.move(c, deck);
    state.shuffle(deck);
    const ZoneId life = state.zones.find(p, ZoneKind::LifeCloth);
    // 「次に対戦相手が行うリフレッシュは「…ルリグデッキからカード１枚をルリグトラッシュに置く。」になる」(WX25-P2-009): 라이프 대신 루리그 덱 1장
    bool ldeck = false;
    if (effects.seen(EFFECT_REFRESH_LDECK))
      for (Effect* e : player_effects(p, EFFECT_REFRESH_LDECK)) {
        if (e->property & EFFECT_FLAG_NEXT_USE) delete_effect(e->id);
        ldeck = true;
        break;
      }
    if (ldeck) {
      const std::vector<CardIdx> ld = state.zones.get(state.zones.find(p, ZoneKind::LrigDeck)).cards;
      if (!ld.empty()) {
        Response r = co_await ask(pick_one(p, HINT_SELECT, ld));
        move_card(r.picks[0], state.zones.find(p, ZoneKind::LrigTrash), REASON_RULE, kNoPlayer);
      }
    } else if (CardIdx top = top_of(life); top != kNoCard && !player_affected(p, EFFECT_NO_REFRESH_LIFE)) {
      move_card(top, trash, REASON_RULE, kNoPlayer);
    }
    ++players[p].refreshes_this_turn;
    msg_player(WX_MSG_REFRESH, p);
    Event ev;
    ev.code = EVENT_REFRESH;
    ev.player = p;
    raise(ev);
    if (p == turn_player && players[p].refreshes_this_turn == 2) end_turn_requested_ = true;
    any = true;
  }

  // 6. 레조나가 루리그 덱·루리그 트래시·시그니 존·치어 존 밖 → 루리그 덱
  // 7. 루리그·키가 루리그 덱·루리그 트래시·루리그 존·시그니 존·치어 존 밖 → 루리그 트래시
  //    둘 다 「표기상」 종류를 본다(용어집: レゾナ 5)
  for (CardIdx c = 0; c < state.cards.size(); ++c) {
    const Card& card = state.cards.get(c);
    if (card.zone == kNoZone || card.host != kNoCard) continue;
    const uint32_t printed = data(card.cid).type;
    const ZoneKind k = state.zones.get(card.zone).kind;
    // 레조나인 クラフト가 제외되면 그대로 게임 밖(WXDi-P11-TK01 「場を離れるとゲームから除外される」)
    const bool deck_side = k == ZoneKind::LrigDeck || k == ZoneKind::LrigTrash || k == ZoneKind::Signi ||
                           k == ZoneKind::Cheer || (k == ZoneKind::Exclude && (printed & TYPE_CRAFT));
    if (printed & TYPE_RESONA) {
      if (!deck_side) {
        move_card(c, zone_of(c, ZoneKind::LrigDeck), REASON_RULE, kNoPlayer);
        any = true;
      }
    } else if (printed & (TYPE_LRIG | TYPE_ASSIST_LRIG | TYPE_KEY)) {
      // 게임에서 제외된 것은 게임 밖이라 옮기지 않는다(PR-469 「ゲームから除外する」)
      const bool ok = deck_side || k == ZoneKind::LrigCenter || k == ZoneKind::LrigAssist || k == ZoneKind::Key ||
                      k == ZoneKind::Exclude;
      if (!ok) {
        move_card(c, zone_of(c, ZoneKind::LrigTrash), REASON_RULE, kNoPlayer);
        any = true;
      }
    }
  }

  // 8. 놓인·붙은 카드 상한 초과: 【アクセ】가 붙일 수 있는 장수보다 많으면 시그니 쪽 플레이어가 골라 트래시(WX16-031 FAQ 2)
  for (PlayerId p : order)
    for (CardIdx s : field_signi(p, true)) {
      const size_t cap = acce_cap(s), n = state.acce_count(s);
      if (n <= cap) continue;
      std::vector<CardIdx> acces;
      for (CardIdx a : state.cards.get(s).attached)
        if (state.cards.get(a).acce) acces.push_back(a);
      Request r = pick_one(p, HINT_RULE_TRASH, acces);
      r.min = r.max = static_cast<uint32_t>(n - cap);
      Response res = co_await ask(std::move(r));
      for (uint32_t a : res.picks) move_card(a, zone_of(a, ZoneKind::Trash), REASON_RULE, kNoPlayer);
      any = true;
    }

  // 9. 시그니·키의 한정 조건이 센터 루리그 타입과 다르면 트래시
  for (PlayerId p : order) {
    if (center_lrig(p) == kNoCard) continue;
    std::vector<CardIdx> bad;
    for (CardIdx s : field_signi(p, true))
      if (!limit_cond_ok(s, p)) bad.push_back(s);
    // 「無色のシグニを場に出せず…（すでに場に出ている無色のシグニはトラッシュに置かれる）」(WX14-017)
    if (effects.seen(EFFECT_CANNOT_PLAY))
      for (CardIdx s : field_signi(p, true))
        if (std::find(bad.begin(), bad.end(), s) == bad.end())
          for (Effect* e : affecting(s, EFFECT_CANNOT_PLAY))
            if (e->property & EFFECT_FLAG_RULE_TRASH) {
              bad.push_back(s);
              break;
            }
    for (CardIdx key : state.zones.get(state.zones.find(p, ZoneKind::Key)).cards)
      if (!limit_cond_ok(key, p)) bad.push_back(key);
    for (CardIdx s : bad)
      if (!co_await ask_leave_guard(s, false)) move_card(s, zone_of(s, ZoneKind::Trash), REASON_RULE, kNoPlayer);
    any |= !bad.empty();
  }

  // 키가 여러 장인데 「キーを好きな枚数」가 없어졌으면 1장만 남기고 루리그 트래시에(WXK03-003A FAQ 5·6, WXK03-003B FAQ 3)
  for (PlayerId p : order) {
    const ZoneId kz = state.zones.find(p, ZoneKind::Key);
    while (state.zones.get(kz).cards.size() > key_max(p)) {
      Response r = co_await ask(pick_one(p, HINT_RULE_TRASH, state.zones.get(kz).cards));
      const CardIdx out = static_cast<CardIdx>(r.picks[0]);
      move_card(out, zone_of(out, ZoneKind::LrigTrash), REASON_RULE, kNoPlayer);
      any = true;
    }
  }

  // 10. 루리그 타입이 완전히 같은 루리그가 여럿이면 센터가 아닌 쪽 묶음을 루리그 트래시로
  for (PlayerId p : order) {
    std::vector<CardIdx> lrigs;
    for (ZoneId z : state.zones.in_group(p, ZG_LRIG)) {
      const ZoneKind k = state.zones.get(z).kind;
      if (k != ZoneKind::LrigCenter && k != ZoneKind::LrigAssist) continue;
      if (CardIdx c = occupant(z); c != kNoCard) lrigs.push_back(c);
    }
    auto types = [&](CardIdx c) {
      auto t = lrig_types_of(c);
      std::sort(t.begin(), t.end());
      return t;
    };
    const CardIdx center = center_lrig(p);
    for (size_t i = 0; i < lrigs.size(); ++i)
      for (size_t j = i + 1; j < lrigs.size(); ++j) {
        if (types(lrigs[i]) != types(lrigs[j])) continue;
        CardIdx out = lrigs[i] == center ? lrigs[j] : lrigs[j] == center ? lrigs[i] : kNoCard;
        if (out == kNoCard) {
          Response r = co_await ask(pick_one(p, HINT_RULE_TRASH, {lrigs[i], lrigs[j]}));
          out = r.picks[0];
        }
        move_card(out, zone_of(out, ZoneKind::LrigTrash), REASON_RULE, kNoPlayer);
        any = true;
        co_return any;  // 장이 바뀌었으니 다시 훑는다
      }
  }

  // 다음 점검에서 「레벨이 바뀐 시그니」를 가리기 위해 지금 레벨을 적어 둔다
  last_levels_.clear();
  for (PlayerId p : order)
    for (CardIdx s : field_signi(p, true)) last_levels_[state.cards.get(s).oid] = level_of(s);
  co_return any;
}

}  // namespace wx
