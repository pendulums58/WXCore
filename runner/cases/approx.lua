-- 근사를 걷어 낸 카드(docs/approximations.md). 근거는 카드별 FAQ(cards.json)

local WS, OPP, LV, LV0 = 200000, 101000, 300400, 300401

local function base(t, types, color, level)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:lrig(LV, level or 4, 11, types or {"タマ"}, color or COLOR_WHITE)
  t:lrig(LV0, 0, 0, types or {"タマ"}, color or COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV, 1, "lrig_center")
  return t:put(LV, 0, "lrig_center")
end

local function main(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- want 힌트가 올 때까지 다른 요청은 첫 선택지로
local function until_hint(t, want)
  for _ = 1, 60 do
    t:step()
    local r = t:request()
    if not r then return false end
    if r.hint == want then return true end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  return false
end

case("白羅星　ジ・アース: 상대 센터 루리그의 「基本」 리미트가 5(다른 리미트 수정은 그 위에)", "WXEX1-26", function(t)
  base(t, {"サシェ"})
  t:put(t:no("WXEX1-26"), 0, "signi_left")
  local oc = t:center(1)
  main(t)
  t:expect(t:limit(oc) == 5, "11 → 5 " .. t:limit(oc))
  t:single(oc, EFFECT_UPDATE_LIMIT, 1, 1)
  t:expect(t:limit(oc) == 6, "+1은 그 위에 " .. t:limit(oc))
end)

case("カーニバル　†Q†: 【起】 뒤로 이 게임 동안 키를 2장까지(3장째를 내면 남길 2장을 고른다)", "WXK02-004", function(t)
  base(t)
  local c = t:put(t:no("WXK02-004"), 0, "lrig_center")
  local k1, k2, k3 = t:put(6384, 0, "lrig_deck"), t:put(6393, 0, "lrig_deck"), t:put(6628, 0, "lrig_deck")
  t:put(WS, 0, "ena")
  t:add_coin(0, 4)
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, c, 0)))
  t:expect(t:wait(HINT_SELECT) and t:answer(k1))
  t:expect(t:wait(HINT_MAIN) and t:is_in(k1, 0, "key"))
  t:expect(t:answer(t:action(ACT_KEY, k2)))
  t:expect(until_hint(t, HINT_MAIN) and #t:cards(0, "key") == 2, "2장까지")
  t:expect(t:answer(t:action(ACT_KEY, k3)))
  t:expect(until_hint(t, HINT_RULE_TRASH), "넘으면 룰 처리로 고른다")
  t:expect(t:answer(k1))
  t:expect(until_hint(t, HINT_MAIN) and #t:cards(0, "key") == 2 and t:is_in(k1, 0, "lrig_trash"))
end)

case("カーニバル　－Ｋ－: 엑시드 1로 내 시그니가 트래시 시그니와 같은 카드가 된다(능력까지, 받던 효과는 사라진다)", "WXK04-005 FAQ 1·7", function(t)
  local c = base(t)
  t:put(t:no("WXK04-005"), 0, "key")
  t:put_under(t:put(LV0, 0, "lrig_trash"), c)
  local mine = t:put(WS, 0, "signi_left")
  local src = t:put(143, 0, "trash")  -- 幻竜 アパト(한정 없음, 능력이 있다)
  t:single(mine, EFFECT_UPDATE_POWER, 5000, 0)
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK))
  t:expect(t:answer(t:action(ACT_ABILITY, c, 0)))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(mine))
  t:expect(t:wait(HINT_TARGET) and t:answer(src))
  t:expect(until_hint(t, HINT_PRE_ATTACK))
  t:expect(t:text(mine) == 143 and #t:abilities(mine) > 0, "그 카드의 능력까지")
  t:expect(t:power(mine) ~= 6000, "+5000은 이어받지 않는다 " .. t:power(mine))
end)

case("幻竜　タルボ: 어택 페이즈 개시 시 《赤》을 내면 레벨 2인 채로 내 ＜龍獣＞와 같은 카드가 된다", "WX21-034", function(t)
  base(t, {"ユヅキ"}, COLOR_RED)
  local talbo = t:put(t:no("WX21-034"), 0, "signi_left")
  local apato = t:put(143, 0, "signi_center")  -- 幻竜 アパト(레벨 3)
  t:signi(201003, 1000, COLOR_RED, 1)
  t:put(201003, 0, "ena")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_TARGET) and t:answer(apato))
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1), "《赤》을 낼까")
  t:expect(until_hint(t, HINT_PRE_ATTACK))
  t:expect(t:text(talbo) == 143 and t:level(talbo) == 2, "アパト가 되고 레벨 2")
  t:expect(t:count(0, "ena") == 0)
end)

case("極装　オニマル: 장의 ＜アーム＞ 1체에 에나·트래시의 ＜アーム＞ 1장씩 겹쳐 낸다", "WXK05-035 FAQ 2", function(t)
  base(t, {"リル"}, COLOR_RED)
  t:card{cid = 204001, power = 1000, level = 1, classes = {"精武：アーム"}, color = COLOR_RED}
  local o = t:put(t:no("WXK05-035"), 0, "hand")
  t:put(204001, 0, "signi_left")
  local en, tr = t:put(204001, 0, "ena"), t:put(204001, 0, "trash")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, o, "signi_left")))
  t:expect(t:wait(HINT_SELECT) and t:answer(en, tr))
  t:expect(t:wait(HINT_MAIN))
  t:expect(#t:under(o) == 3 and t:count(0, "ena") == 0 and t:count(0, "trash") == 0)
end)

case("撃弩砲　グスクル: 《ドーラ》《グスタフト》《ドスラフ》 1체씩 3체 위에만 낸다", "WX20-038", function(t)
  base(t, {"タマ"}, COLOR_WHITE, 5)
  local g = t:put(t:no("WX20-038"), 0, "hand")
  local a, b = t:put(1412, 0, "signi_left"), t:put(572, 0, "signi_center")
  main(t)
  t:expect(t:action(ACT_PLAY, g, "signi_left") == nil, "2체뿐")
  base(t, {"タマ"}, COLOR_WHITE, 5)
  g = t:put(t:no("WX20-038"), 0, "hand")
  a, b = t:put(1412, 0, "signi_left"), t:put(572, 0, "signi_center")
  local c = t:put(1413, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, g, "signi_left")))
  t:expect(t:wait(HINT_SELECT) and t:answer(b, c))
  t:expect(t:wait(HINT_MAIN) and #t:under(g) == 3)
end)

case("超罠　チュモーイ: 패로 되돌린 【トラップ】가 있던 존에 패의 카드를 【トラップ】으로(존을 묻지 않는다)", "WX16-028", function(t)
  base(t, {"あや"}, COLOR_BLUE)
  local old = t:put(WS, 0, "hand")
  t:set_trap(old, 0, "signi_center")
  local ch = t:put(t:no("WX16-028"), 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, ch, "signi_left")))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(old))
  t:expect(t:wait(HINT_SELECT), "패에서 고른다")
  local pick = t:request().options[1]
  t:expect(t:answer(pick))
  t:expect(t:wait(HINT_MAIN), "존은 묻지 않는다")
  t:expect(t:trap(0, "signi_center") == pick)
end)

-- ── 「能力を新たに得られない」·「能力を失わない」(용어집: 能力を新たに得られない) ──

case("コードメイズ　セレドゥ: 대상은 턴 끝까지 능력을 잃고, 그 뒤 한 번 주는 부여도 계속 주는 부여도 얻지 못한다", "WX11-057, 용어집: 能力を新たに得られない", function(t)
  base(t, {"イオナ"})
  local x = t:put(OPP, 1, "signi_left")
  local s = t:put(t:no("WX11-057"), 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(x))
  t:expect(until_hint(t, HINT_MAIN))
  t:grant(x, EFFECT_ASSASSIN, 0, 1)
  t:field(EFFECT_LANCER, 0, 1, LOCATION_SZONE, 0, 0)
  t:expect(not t:keyword(x, EFFECT_ASSASSIN), "한 번 주는 부여는 못 얻는다")
  t:expect(not t:keyword(x, EFFECT_LANCER), "계속 주는 부여도 못 얻는다")
end)

case("コードキャッスル　ヴェルサ: 상대 시그니는 그 상대(이쪽)의 효과로만 새로 능력을 못 얻는다. 먼저 얻은 한 번짜리는 남는다", "WX14-023 FAQ 2, 용어집: 能力を新たに得られない", function(t)
  base(t, {"イオナ"}, COLOR_WHITE, 5)
  local x = t:put(OPP, 1, "signi_left")
  t:grant(x, EFFECT_DOUBLE_CRUSH, 0, 0)  -- 이쪽 효과로 먼저 얻었다
  t:put(t:no("WX14-023"), 0, "signi_left")
  main(t)
  t:grant(x, EFFECT_ASSASSIN, 0, 0)  -- 이쪽(상대) 효과
  t:grant(x, EFFECT_LANCER, 0, 1)    -- 자기 효과
  t:expect(t:keyword(x, EFFECT_DOUBLE_CRUSH), "먼저 얻은 한 번짜리는 남는다")
  t:expect(not t:keyword(x, EFFECT_ASSASSIN), "상대 효과로는 못 얻는다")
  t:expect(t:keyword(x, EFFECT_LANCER), "자기 효과로는 얻는다")
end)

case("古代の炎魔　グレンデ: 내 다른 빨강 시그니는 상대 효과로 능력을 잃지 않는다(자기 효과로는 잃는다)", "WXK10-024 FAQ 1", function(t)
  for _, by in ipairs{1, 0} do
    base(t, {"タマ"}, COLOR_RED)
    t:signi(201003, 1000, COLOR_RED, 1)
    t:put(t:no("WXK10-024"), 0, "signi_left")
    local y = t:put(201003, 0, "signi_center")
    t:grant(y, EFFECT_LANCER, 0, 0)
    t:single(y, EFFECT_LOSE_ABILITY, 0, by)
    main(t)
    t:expect(t:keyword(y, EFFECT_LANCER) == (by == 1), by == 1 and "상대 효과로는 안 잃는다" or "자기 효과로는 잃는다")
  end
end)

-- ── 이벤트: 업·파워 감소·파워 0 이하·【トラップ】 설치·【出】 발동·라이프 클로스 이동 ──

case("緑肆ノ遊　フリーフォール: 내 시그니가 업 상태가 되면 이 시그니를 업(효과로 업해도)", "WX12-006", function(t)
  base(t, {"アイヤイ"}, COLOR_GREEN)
  local f = t:put(t:no("WX12-006"), 0, "signi_left")
  local x = t:put(WS, 0, "signi_center")
  t:set_flags(x, 1)  -- 다운
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(f), "フリーフォール가 어택(다운)")
  t:expect(until_hint(t, HINT_TARGET) and t:answer(x), "【自】로 x를 업")
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) or true)
  t:expect(t:flags(f) & 1 == 0, "x가 업되어 フリーフォール도 업")
end)

case("アイン＝テトロド: 상대 시그니의 파워가 0 이하가 되면(바니시되기 전에) 1장 뽑는다", "WX21-067", function(t)
  base(t, {"タマ"}, COLOR_BLACK)
  t:put(t:no("WX21-067"), 0, "signi_left")
  local x = t:put(OPP, 1, "signi_left")
  main(t)
  local before = t:count(0, "hand")
  t:single(x, EFFECT_UPDATE_POWER, -3000, 0)
  t:expect(t:answer(t:action(ACT_END)))  -- 다음 처리에서 트리거와 룰 처리
  t:expect(until_hint(t, HINT_PRE_ATTACK))
  t:expect(t:is_in(x, 1, "ena") and t:count(0, "hand") == before + 1, "바니시되고 1장")
end)

case("フィア＝パトラ: 내 효과로 상대 시그니의 파워가 줄면 줄어든 값만큼 이 시그니 +(상대 효과로는 아니다)", "WX13-036", function(t)
  for _, by in ipairs{0, 1} do
    base(t, {"ハナレ"}, COLOR_BLACK)
    local p = t:put(t:no("WX13-036"), 0, "signi_left")
    local x = t:put(t:no("WX13-036"), 1, "signi_left")
    main(t)
    t:single(x, EFFECT_UPDATE_POWER, -2000, by)
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(until_hint(t, HINT_PRE_ATTACK))
    t:expect(t:power(p) == (by == 0 and 14000 or 12000), (by == 0 and "+2000 " or "그대로 ") .. t:power(p))
  end
end)

case("超罠　ビリリガン: 내 【トラップ】이 설치되면 1장 뽑거나 에나 차지(턴 1회)", "WXEX1-41", function(t)
  base(t, {"あや"}, COLOR_BLUE)
  t:put(t:no("WXEX1-41"), 0, "signi_left")
  local trap = t:put(WS, 0, "hand")
  main(t)
  local before = t:count(0, "hand")
  t:set_trap(trap, 0, "signi_center")
  t:expect(until_hint(t, HINT_MODE) and t:answer(0))
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:count(0, "hand") == before, "설치로 1장 줄고 1장 뽑았다")
end)

case("アイン＝シュミット: 상대 장의 시그니의 【出】 능력이 발동하면 상대가 1장 버린다", "WXEX1-77", function(t)
  base(t, {"ハナレ"}, COLOR_BLACK)
  t:put(t:no("WXEX1-77"), 0, "signi_left")
  local o = t:put(t:no("WX13-036"), 1, "hand")  -- フィア＝パトラ(【出】: 트래시의 레벨 1 ＜毒牙＞를 패에)
  t:card{cid = 205001, power = 1000, level = 1, classes = {"精武：毒牙"}, color = COLOR_BLACK}
  t:put(205001, 1, "trash")
  t:put(OPP, 1, "hand")
  t:put(OPP, 1, "hand")
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN) and t:answer(t:action(ACT_PLAY, o, "signi_left")))
  t:expect(until_hint(t, HINT_DISCARD) and t:request().player == 1, "상대가 버린다")
  t:expect(t:answer(t:request().options[1]))
  t:expect(until_hint(t, HINT_MAIN) and t:count(1, "trash") == 1)
end)

case("炎魔の巨人　スルト: 【出】로 라이프 클로스를 패에 넣으면(다른 영역으로) 【自】가 발동한다", "WXK08-028", function(t)
  base(t, {"タマ"}, COLOR_RED)
  local s = t:put(t:no("WXK08-028"), 0, "hand")
  for _ = 1, 3 do t:put(201003, 0, "ena") end
  t:signi(201003, 1000, COLOR_RED, 1)
  local x = t:put(OPP, 1, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  t:expect(until_hint(t, HINT_TARGET), "라이프 클로스가 옮겨져 【自】")
  t:expect(t:answer(x))
end)

-- ── 기간: 「そのアタックの間」·드로 합계·페이즈 스킵·추가 어택 페이즈 ──

case("弩砲　チタイクウ: 센터 루리그가 어택하면 그 어택 동안만 【ダブルクラッシュ】", "WDA-F01-16", function(t)
  local c = base(t, {"タマ"}, COLOR_RED)
  t:put(t:no("WDA-F01-16"), 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(), "시그니는 어택하지 않는다")
  t:expect(until_hint(t, HINT_ATTACK_LRIG) and t:answer(c))
  t:expect(until_hint(t, HINT_MAIN) or true)
  t:expect(t:count(1, "life_cloth") == 3, "그 어택은 2장 크러시 " .. t:count(1, "life_cloth"))
  t:expect(not t:keyword(c, EFFECT_DOUBLE_CRUSH), "어택이 끝나면 사라진다")
end)

case("EFFECT_DRAW_LIMIT: 그 턴에 뽑는 장수 합계(드로 페이즈 포함)가 제한된다", "WXEX1-10", function(t)
  base(t)
  t:field(EFFECT_DRAW_LIMIT, 1, 0, 0, 1)
  local before = t:count(1, "hand")
  t:begin(1, PHASE_DRAW)
  t:expect(until_hint(t, HINT_ENA_CHARGE), "드로 페이즈 다음 엔나 페이즈")
  t:expect(t:count(1, "hand") == before + 1, "드로 페이즈 2장 대신 1장 " .. t:count(1, "hand") - before)
end)

case("EFFECT_SKIP_PHASE(PHASE_MAIN): 메인 페이즈를 건너뛰고 어택 페이즈로", "WXEX2-19", function(t)
  base(t)
  t:field(EFFECT_SKIP_PHASE, PHASE_MAIN, 0, 0, 1)
  t:begin(1, PHASE_GROW)
  t:step()
  local r = t:request()
  t:expect(r and r.hint ~= HINT_MAIN, "메인 페이즈가 없다")
end)

case("ネクスト・フューチャー: 어택 페이즈 뒤에 어택 페이즈를 하나 더하고, 그 개시 시 내 시그니를 모두 업", "WXK06-026", function(t)
  base(t, {"エマ"}, COLOR_WHITE)
  local sp = t:put(t:no("WXK06-026"), 0, "hand")
  for _ = 1, 4 do t:put(WS, 0, "ena") end
  local s = t:put(WS, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(t:wait(HINT_PAY_ENA) and t:answer(table.unpack(t:cards(0, "ena"), 1, 4)))
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(s), "첫 어택 페이즈")
  t:expect(until_hint(t, HINT_ATTACK_SIGNI), "추가 어택 페이즈에 다시 어택할 수 있다(업)")
  t:expect(t:request().options[1] == s)
end)

-- ── 「…移動しない」·「…できない」 ──

-- 상대(P1)가 쓰는 시험용 시그니: 【出】으로 P0의 에나·패를 모두 트래시에
local TRASHER = 909100
local function trasher(t)
  t:card{cid = TRASHER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(TRASHER, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA+LOCATION_HAND,nil),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
end]])
end

case("大盾　ランタン: 상대 효과로 내 에나·패의 카드는 트래시로 가지 않는다", "WX19-047", function(t)
  base(t)
  trasher(t)
  t:put(t:no("WX19-047"), 0, "signi_left")
  local en, hd = t:put(WS, 0, "ena"), t:put(WS, 0, "hand")
  local x = t:put(TRASHER, 1, "hand")
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN) and t:answer(t:action(ACT_PLAY, x, "signi_left")))
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(en, 0, "ena") and t:is_in(hd, 0, "hand"), "그대로")
end)

case("EFFECT_NO_UP: 업 페이즈에도 업하지 않는다", "WXK10-012", function(t)
  base(t)
  local x = t:put(OPP, 1, "signi_left")
  t:set_flags(x, 1)
  t:field(EFFECT_NO_UP, 0, 0, 0, LOCATION_SZONE)
  t:begin(1, PHASE_UP)
  t:expect(until_hint(t, HINT_ENA_CHARGE))
  t:expect(t:flags(x) & 1 == 1, "다운 그대로")
end)

case("聖笏の威光　ハシュマル: 내 라이프 클로스는 한 턴에 1장까지만 크러시된다", "WX20-032", function(t)
  local c = base(t)
  t:put(t:no("WX20-032"), 1, "signi_left")
  t:grant(c, EFFECT_DOUBLE_CRUSH, 0, 0)
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_LRIG) and t:answer(c))
  t:expect(until_hint(t, HINT_MAIN) or true)
  t:expect(t:count(1, "life_cloth") == 4, "【ダブルクラッシュ】여도 1장 " .. t:count(1, "life_cloth"))
end)

case("アロス＆コードピルルク　ＫＥＹ: 엔나 존에 둔 시그니와 같은 이름의 시그니를 상대는 새로 낼 수 없다", "WXK10-019", function(t)
  base(t)
  local k = t:put(t:no("WXK10-019"), 0, "key")
  t:put(WS, 0, "hand")  -- 첫 【起】(패 1장 버리기)도 쓸 수 있게
  local x = t:put(OPP, 1, "signi_left")
  local same = t:put(OPP, 1, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, k, 1)), "키를 루리그 트래시에")
  t:expect(until_hint(t, HINT_TARGET) and t:answer(x))
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(x, 1, "ena"))
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(until_hint(t, HINT_MAIN) and t:turn_player() == 1)
  t:expect(t:action(ACT_PLAY, same, "signi_left") == nil, "다음 턴에 같은 이름은 못 낸다")
end)

-- ── 【英知】·【レイヤー】 ──

-- 【自】英知=N: 어택했을 때(아무것도 안 한다)
local EI = 909200
local function eichi_signi(t, level, n)
  t:card{cid = EI, power = 1000, level = level, classes = {"精像：英知"}, color = COLOR_WHITE}
  t:script(EI, string.format([[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(aux.EichiCon(%d))
  e1:SetOperation(function() end)
  c:RegisterEffect(e1)
end]], n))
end

case("答英の採点: 내 【自】의 【英知】 능력이 발동하면 이 시그니를 업한다", "WX19-066", function(t)
  base(t)
  eichi_signi(t, 3, 6)
  local a = t:put(t:no("WX19-066"), 0, "signi_left")
  local x = t:put(EI, 0, "signi_center")
  t:set_flags(a, 1)
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(x))
  t:expect(until_hint(t, HINT_ATTACK_SIGNI))
  t:expect(t:flags(a) & 1 == 0, "英知=6(3+3) 【自】가 발동해 업")
end)

case("追英の文章: 英知=8이면 이 시그니가 크러시한 카드의 라이프 버스트는 발동하지 않는다", "WX16-067", function(t)
  base(t, nil, nil, 5)
  eichi_signi(t, 5, 99)
  t:card{cid = 909201, power = 1000, level = 1, color = COLOR_WHITE, burst = 1}
  local a = t:put(t:no("WX16-067"), 0, "signi_left")
  local x = t:put(EI, 0, "signi_center")
  t:put(909201, 1, "life_cloth")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  local burst = false
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_ATTACK_SIGNI then break end
    if r.hint == HINT_LIFEBURST then burst = true end
    if r.hint == HINT_MODE then t:answer(2) else t:answer(r.options[1]) end  -- 레벨은 바꾸지 않는다
  end
  t:expect(not burst, "버스트를 묻지 않는다")
end)

case("幻怪　フゥライ: 트래시의 ＜怪異＞의 《レイヤーアイコン》 능력을 얻는다", "WDA-F04-19", function(t)
  base(t, {"ドーナ"})
  local f = t:put(t:no("WDA-F04-19"), 0, "signi_left")
  t:put(t:no("WX16-052"), 0, "trash")
  t:put(WS, 0, "ena")
  main(t)
  local p = t:power(f)
  t:expect(t:answer(t:action(ACT_ABILITY, f, 0)))
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:power(f) == p + 1000, "カラカサ의 ＋1000 " .. t:power(f))
end)

case("真幸の冥者　ハナレ: 상대 효과로 시그니 파워는 ＋되지 않는다(－는 된다)", "WX22-013", function(t)
  base(t)
  t:put(t:no("WX22-013"), 0, "lrig_center")
  local a, b = t:put(WS, 0, "signi_left"), t:put(OPP, 1, "signi_left")
  t:field(EFFECT_UPDATE_POWER, 1000, 1, LOCATION_SZONE, LOCATION_SZONE, 0)
  t:field(EFFECT_UPDATE_POWER, -500, 1, LOCATION_SZONE, LOCATION_SZONE, 0)
  t:expect(t:power(a) == 500 and t:power(b) == 2500, "＋1000은 무시, －500만 " .. t:power(a) .. "/" .. t:power(b))
  t:field(EFFECT_UPDATE_POWER, 2000, 0, LOCATION_SZONE, 0, 0)
  t:expect(t:power(a) == 2500, "내 효과의 ＋는 된다 " .. t:power(a))
end)

-- ── 에나 지불 ──

-- 【起】 코스트만 있는 시험용 시그니. limit이면 《無》는 그 색으로만
local PAYER = 909300
local function payer(t, cost, limit)
  t:card{cid = PAYER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PAYER, string.format([[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetEnaCost("%s")
  %s
  e1:SetOperation(function() end)
  c:RegisterEffect(e1)
end]], cost, limit and ("e1:SetPayLimit(function() return " .. limit .. " end)") or ""))
end

case("アイヤイ★ディール: 이 키를 루리그 트래시에 놓고 아무 색 에나 2개를 낸다", "WXK02-023", function(t)
  base(t)
  payer(t, "{R}{U}")
  local k = t:put(t:no("WXK02-023"), 0, "key")
  local x = t:put(PAYER, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, x, 0)), "에나가 없어도 쓸 수 있다")
  t:expect(t:wait(HINT_PAY_ENA) and t:answer(k))
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(k, 0, "lrig_trash"), "키는 루리그 트래시로")
end)

case("幻獣　コサキ: 에나의 《オサキ》 1장으로 《緑》《緑》를 낸다(《無》는 안 된다)", "WX09-032", function(t)
  base(t)
  payer(t, "{G}{G}")
  t:put(t:no("WX09-032"), 0, "signi_center")
  local o = t:put(t:no("WX01-033"), 0, "ena")
  local x = t:put(PAYER, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, x, 0)))
  t:expect(t:wait(HINT_PAY_ENA) and t:answer(o), "《緑》《緑》를 1장으로")
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(o, 0, "trash"))
end)

case("SetPayLimit: 《無》는 정한 색으로만 낼 수 있다", "WX19-004", function(t)
  base(t)
  payer(t, "{C}", "COLOR_WHITE|COLOR_BLACK")
  t:card{cid = 909301, power = 1000, level = 1, color = COLOR_RED}
  local r = t:put(909301, 0, "ena")
  local x = t:put(PAYER, 0, "signi_left")
  main(t)
  t:expect(t:action(ACT_ABILITY, x, 0) == nil, "적 에나로는 못 낸다")
end)

case("サポーター　鈴原るる: 《赤》·《青》를 낼 때 《白》를 대신 낼 수 있다", "WXK10-015", function(t)
  base(t)
  payer(t, "{R}{U}")
  t:put(t:no("WXK10-015"), 0, "key")
  local a, b = t:put(WS, 0, "ena"), t:put(WS, 0, "ena")
  local x = t:put(PAYER, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, x, 0)))
  t:expect(t:wait(HINT_PAY_ENA) and t:answer(a, b), "백 2장으로 적·청")
end)

-- ── 아래 카드 ──

local WPN = 909400  -- ＜ウェポン＞ 레벨 1
local function weapon(t)
  t:card{cid = WPN, power = 1000, level = 1, classes = {"精武：ウェポン"}, color = COLOR_BLACK}
end

case("小書　アルベル: 이 카드 위의 ＜ウェポン＞는 파워 ＋2000", "WXK08-086", function(t)
  base(t)
  weapon(t)
  local w = t:put(WPN, 0, "signi_left")
  t:put_under(t:put(t:no("WXK08-086"), 0, "trash"), w)
  t:expect(t:power(w) == 3000, "1000 + 2000 " .. t:power(w))
end)

case("爆書　カゲシ: 내 시그니 아래의 ＜ウェポン＞를 대상으로 하여 패에", "WDK15-015", function(t)
  base(t, {"ナナシ"})
  weapon(t)
  local w = t:put(WPN, 0, "signi_left")
  local u = t:put(WPN, 0, "trash")
  t:put_under(u, w)
  local k = t:put(t:no("WDK15-015"), 0, "hand")
  t:put(WPN, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, k, "signi_center")))
  t:expect(until_hint(t, HINT_USE_TRIGGER) and t:answer(1), "【出】《黒》를 쓴다")
  t:expect(until_hint(t, HINT_TARGET) and t:answer(u), "아래 카드를 대상으로")
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(u, 0, "hand"))
end)

case("弩書　ピカトリクス: 이 시그니 아래에 있던 ＜ウェポン＞만 대상으로 할 수 있다", "WXK10-054", function(t)
  base(t)
  weapon(t)
  t:card{cid = 909401, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(909401, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:GetCode()~=id end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.Banish(tc) end end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(t:no("WXK10-054"), 0, "signi_left")
  local u = t:put(WPN, 0, "trash")
  t:put_under(u, p)
  local other = t:put(WPN, 0, "trash")
  local b = t:put(909401, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, b, 0)))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(p))
  t:expect(until_hint(t, HINT_TARGET), "【自】 대상")
  local opts = t:request().options
  t:expect(#opts == 1 and opts[1] == u, "아래에 있던 것만 " .. #opts)
  t:expect(t:answer(u) and until_hint(t, HINT_MAIN) and t:is_in(u, 0, "hand") and t:is_in(other, 0, "trash"))
end)

-- ── 【トラップ】·라이프 버스트 ──

-- want 힌트가 몇 번 오는지 센다(그 밖의 요청은 첫 선택지, 예/아니오는 예). stop 힌트에서 멈춘다
local function count_hint(t, want, stop)
  local n = 0
  for _ = 1, 60 do
    t:step()
    local r = t:request()
    if not r or r.hint == stop then break end
    if r.hint == want then n = n + 1 end
    if r.hint == HINT_LIFEBURST or r.hint == HINT_USE_TRIGGER then t:answer(1)
    elseif r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE then t:answer(t:action(ACT_END))
    elseif r.hint == HINT_ORDER then t:answer(table.unpack(r.options))
    else t:answer(r.options[1]) end
  end
  return n
end

case("EFFECT_NO_BURST + NEXT_USE: 다음에 크러시되는 맨 위 1장만 버스트가 발동하지 않는다", "WXEX1-72", function(t)
  local c = base(t)
  t:put(t:no("WX19-025"), 1, "life_cloth")
  t:put(t:no("WX19-025"), 1, "life_cloth")
  t:grant(c, EFFECT_DOUBLE_CRUSH, 0, 0)
  t:card{cid = 909502, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909502, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_NO_BURST)
  e1:SetProperty(EFFECT_FLAG_NEXT_USE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  c:RegisterEffect(e1)
end]])
  t:put(909502, 0, "signi_right")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_LRIG) and t:answer(c))
  t:expect(count_hint(t, HINT_LIFEBURST, HINT_ATTACK_LRIG) == 1, "2장 중 1장만 묻는다")
end)

case("ＤＹＮＡＭＩＴＥ: 체크 존의 카드의 라이프 버스트를 발동하고, 그 카드는 대신 트래시로", "WX21-Re20", function(t)
  base(t, {"エルドラ"}, COLOR_BLUE)
  local x = t:put(t:no("WX19-025"), 0, "main_deck")
  local a = t:put(t:no("WX21-Re20"), 0, "hand")
  t:card{cid = 909501, power = 1000, level = 1, color = COLOR_BLUE}
  t:put(909501, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, a)))
  t:expect(t:wait(HINT_PAY_ENA) and t:answer(t:cards(0, "ena")[1]))
  count_hint(t, nil, HINT_MAIN)
  t:expect(t:is_in(x, 0, "trash"), "에나가 아니라 트래시")
end)

case("大罠　ドッキリ: 체크 존에 둔 카드의 《トラップアイコン》을 발동하고 트래시로", "WX19-025", function(t)
  base(t, {"あや"})
  local d = t:put(t:no("WX19-025"), 0, "signi_left")
  local x = t:put(t:no("WX19-025"), 0, "main_deck")
  local ena = t:count(0, "ena")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(d))
  count_hint(t, nil, HINT_ATTACK_LRIG)
  t:expect(t:is_in(x, 0, "trash") and t:count(0, "ena") == ena + 2, "트랩으로 2장 에나, 그 카드는 트래시 " .. t:count(0, "ena"))
end)

-- ── 레벨 참조 ──

-- 【起】: 덱 맨 위가 레벨 N으로 다룰 수 있으면 패에
local PROBE = 909600
local function probe(t, n)
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, string.format([[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetDecktopGroup(tp,1):GetFirst()
    if x and x:CanBeLevel(%d) then Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e1)
end]], n))
end

case("「レベル４として扱ってもよい」: 덱의 이 카드는 레벨 4로 다룰 수 있다(3은 안 된다)", "WX18-067", function(t)
  base(t)
  probe(t, 3)
  local x = t:put(t:no("WX18-067"), 0, "main_deck")
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:is_in(x, 0, "main_deck"), "레벨 3으로는 다룰 수 없다")
end)

case("「１～３いずれかのレベル」: 1~3은 되고 4는 안 된다", "WX17-061", function(t)
  base(t)
  probe(t, 4)
  local x = t:put(t:no("WX17-061"), 0, "main_deck")
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:is_in(x, 0, "main_deck"), "레벨 4로는 다룰 수 없다")
end)

case("「レベル４として扱ってもよい」: 레벨 4로 찾을 수 있다", "WX18-067", function(t)
  base(t)
  probe(t, 4)
  local x = t:put(t:no("WX18-067"), 0, "main_deck")
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:is_in(x, 0, "hand"), "레벨 4로 다뤄 패에")
end)

-- ── 【アクセ】 ──

case("コードイート　ダイフク: 이 시그니에 아크세하는 【起】 코스트는 《緑×1》 감소", "WX16-044 FAQ 1", function(t)
  base(t)
  local d = t:put(t:no("WX16-044"), 0, "signi_left")
  local a = t:put(t:no("WX16-045"), 0, "ena")
  local g = t:put(t:no("WX16-045"), 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, a, 0)), "《緑》 1장뿐인 에나로도 쓸 수 있다")
  t:expect(t:wait(HINT_TARGET) and t:answer(d))
  t:expect(t:wait(HINT_PAY_ENA) and t:request().min == 1, "코스트 1")
  t:expect(t:answer(g) and until_hint(t, HINT_MAIN))
  t:expect(t:keyword(d, EFFECT_NO_MOVE), "아크세되어 바니시되지 않는다")
end)

case("コードオーダー　ウェディング: 【アクセ】 2장, 한도를 잃으면 룰로 넘치는 것을 트래시에", "WX16-031 FAQ 2", function(t)
  base(t, {"メル"})
  local w = t:put(t:no("WX16-031"), 0, "signi_left")
  local a, b = t:put(WS, 0, "trash"), t:put(WS, 0, "trash")
  t:attach(a, w, true)
  t:attach(b, w, true)
  t:single(w, EFFECT_LOSE_ABILITY, 0, 1)
  main(t)
  t:expect(t:answer(t:action(ACT_END)) and until_hint(t, HINT_RULE_TRASH) and t:answer(a), "룰로 하나 고른다")
  t:step()
  local gone = (t:is_in(a, 0, "trash") and 1 or 0) + (t:is_in(b, 0, "trash") and 1 or 0)
  t:expect(gone == 1, "1장만 트래시 " .. gone)
end)

-- ── 「このアタックで…ダメージを与えない」 ──

case("緑子: 어택한 시그니와 색이 같은 시그니를 버리면 그 어택으로는 대미지를 받지 않는다", "WX14-003", function(t)
  base(t)
  t:put(t:no("WX14-003"), 0, "lrig_center")
  local x = t:put(OPP, 1, "signi_left")
  local r = t:put(OPP, 0, "hand")
  t:begin(1, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(x))
  for _ = 1, 20 do
    t:step()
    local q = t:request()
    if not q or q.hint == HINT_ATTACK_SIGNI or q.hint == HINT_ATTACK_LRIG then break end
    if q.hint == HINT_SCRIPT or q.hint == HINT_USE_TRIGGER then t:answer(1)  -- 버린다
    elseif q.hint == HINT_DEFENSE or q.hint == HINT_GUARD then t:answer(t:action(ACT_END) or q.options[1])
    else t:answer(q.options[1]) end
  end
  t:expect(t:is_in(r, 0, "trash") and t:count(0, "life_cloth") == 5, "버리고 대미지 없음 " .. t:count(0, "life_cloth"))
end)

-- ── 「…しないかぎりアタックできない」 ──

case("EFFECT_ATTACK_COST: 패 3장을 버리지 않으면 어택할 수 없다(어택할 때 낸다)", "SP38-003 FAQ 1", function(t)
  for _, n in ipairs{2, 3} do
    base(t)
    local x = t:put(OPP, 1, "signi_left")
    for _ = 1, n do t:put(OPP, 1, "hand") end
    t:field(EFFECT_ATTACK_COST, 3, 0, 0, LOCATION_SZONE, 0)
    t:begin(1, PHASE_ATTACK)
    local offered = false
    for _ = 1, 30 do
      t:step()
      local r = t:request()
      if not r or r.hint == HINT_ATTACK_LRIG then break end
      if r.hint == HINT_ATTACK_SIGNI then
        for _, o in ipairs(r.options) do offered = offered or o == x end
        if offered then t:answer(x) else t:answer() end
      elseif r.hint == HINT_DISCARD then t:answer(table.unpack(r.options))
      elseif r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE then t:answer(t:action(ACT_END))
      else t:answer(r.options[1]) end
    end
    t:expect(offered == (n == 3), "패 " .. n .. "장")
    if n == 3 then t:expect(t:count(1, "hand") == 0 and t:count(0, "life_cloth") == 4, "3장 버리고 어택") end
  end
end)

-- ── 클래스 상실 ──

-- 【起】: 시그니 존 가운데의 시그니가 ＜怪異＞·＜アーム＞인지 전역 CLS에 적는다
local CLSPROBE = 909700
local function cls_probe(t)
  t:card{cid = CLSPROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(CLSPROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(function(y) return y:GetCode()~=id and y:IsSigni() end,tp,LOCATION_SZONE,0,nil)
    local r=""
    for y in x:Iter() do r=r..(y:IsClass(0,RACE_KAII) and "K" or "-")..(y:IsClass(0,RACE_ARM) and "A" or "-")..(y:IsClass(0,RACE_UCHU) and "U" or "-").." " end
    CLS=r
  end)
  c:RegisterEffect(e1)
end]])
end

case("幻怪　ヒトダマ: 대상은 클래스를 잃고 ＜怪異＞만 갖는다", "WX21-049", function(t)
  base(t, {"ドーナ"})
  cls_probe(t)
  t:card{cid = 909701, power = 1000, level = 1, classes = {"精武：アーム"}, color = COLOR_RED}
  local h = t:put(t:no("WX21-049"), 0, "signi_left")
  local x = t:put(909701, 0, "signi_center")
  local p = t:put(CLSPROBE, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(x) and until_hint(t, HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("CLS") == "K-- K-- ", "＜アーム＞를 잃고 ＜怪異＞ " .. tostring(t:global("CLS")))
end)

case("羅星姫　リゲルル: 모든 클래스를 가진다", "WX21-021", function(t)
  base(t)
  cls_probe(t)
  t:put(t:no("WX21-021"), 0, "signi_left")
  local p = t:put(CLSPROBE, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("CLS") == "KAU ", "＜怪異＞·＜アーム＞·＜宇宙＞ 모두 " .. tostring(t:global("CLS")))
end)

-- ── 배치 바꾸기 ──

case("Duel.Rearrange: 상대 어택 페이즈 시작에 내 시그니를 마음대로 다시 배치한다", "WXK06-043", function(t)
  base(t, {"ウムル"})
  local a = t:put(t:no("WXK06-043"), 0, "signi_left")
  local b = t:put(WS, 0, "signi_center")
  t:begin(1, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_REARRANGE) and t:answer(a), "옮길 카드")
  t:expect(t:wait(HINT_ZONE) and #t:request().options == 2 and t:answer(t:request().options[2]), "오른쪽 빈 존으로")
  t:expect(t:wait(HINT_REARRANGE) and t:answer(b), "한 번 더")
  t:expect(t:wait(HINT_ZONE) and t:answer(t:request().options[1]), "왼쪽으로")
  t:expect(t:wait(HINT_REARRANGE) and t:answer(), "그만")
  t:step()
  t:expect(t:is_in(a, 0, "signi_right") and t:is_in(b, 0, "signi_left"), "a 오른쪽, b 왼쪽")
end)

-- ── 대체 효과 ──

-- 【起】: 장의 시그니 하나를 골라(MODE: 얼리면 먼저 동결) 바니시한다
local BANISHER = 909800
local function banisher(t, freeze)
  t:card{cid = BANISHER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(BANISHER, string.format([[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetCode()~=id end,tp,LOCATION_SZONE,LOCATION_SZONE,nil)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if %s then Duel.Freeze(x) end
    Duel.Banish(x)
  end)
  c:RegisterEffect(e1)
end]], freeze and "true" or "false"))
end

local DENKI = 909801
local function denki(t) t:card{cid = DENKI, power = 1000, level = 1, classes = {"精械：電機"}, color = COLOR_BLUE} end

case("コードハート †C・C・M†: 바니시 대신 다른 ＜電機＞를 바니시한다", "WX12-024", function(t)
  base(t, {"ピルルク"})
  banisher(t)
  denki(t)
  local a = t:put(t:no("WX12-024"), 0, "signi_left")
  local b = t:put(DENKI, 0, "signi_center")
  local p = t:put(BANISHER, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)))
  t:expect(t:wait(HINT_SELECT) and t:answer(a), "바니시할 시그니")
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1), "대신할까")
  t:expect(t:wait(HINT_SELECT) and t:answer(b), "대신 바니시할 ＜電機＞")
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(a, 0, "signi_left") and t:is_in(b, 0, "ena"), "a는 남고 b가 에나에 ")
end)

case("コードハート †C・C・M† 2체: 같은 능력으로 한 바니시를 두 번 대신하지 않는다", "WX12-024 FAQ 6", function(t)
  base(t, {"ピルルク"})
  banisher(t)
  local a = t:put(t:no("WX12-024"), 0, "signi_left")
  local b = t:put(t:no("WX12-024"), 0, "signi_center")
  local p = t:put(BANISHER, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)))
  t:expect(t:wait(HINT_SELECT) and t:answer(a))
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1) and t:wait(HINT_SELECT) and t:answer(b), "A 대신 B")
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1) and t:wait(HINT_SELECT) and t:answer(a), "B 대신 A")
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(a, 0, "ena") and t:is_in(b, 0, "signi_center"), "A는 다시 대신할 수 없어 바니시")
end)

case("弩中砲 グスタフト: 반드시 대신하고 능력을 잃어 두 번째는 바니시된다", "WX13-031 FAQ 2", function(t)
  base(t)
  banisher(t)
  local x = t:put(t:no("WX13-031"), 0, "signi_left")
  local p = t:put(BANISHER, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_SELECT) and t:answer(x))
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(x, 0, "signi_left"), "1번째: 묻지 않고 대신")
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_SELECT) and t:answer(x))
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(x, 0, "ena"), "2번째: 바니시")
end)

case("月光の狩猟 アルテミス: 파워 0의 룰 바니시도 대신하고, 아래가 없어지면 바니시된다", "WX22-034 FAQ 2", function(t)
  base(t)
  banisher(t)
  local x = t:put(t:no("WX22-034"), 0, "signi_left")
  local u = t:put(WS, 0, "trash")
  t:put_under(u, x)
  local o = t:put(OPP, 1, "signi_center")
  local p = t:put(BANISHER, 0, "signi_right")
  t:single(x, EFFECT_UPDATE_POWER, -20000, 1)
  main(t)
  -- 룰 처리는 행동 뒤에 돈다
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_SELECT) and t:answer(o))
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(u, 0, "trash") and t:is_in(x, 0, "ena"), "아래 카드를 트래시에 놓은 뒤 바니시")
end)

case("紅蓮の使い魔 ラー: 상대 턴의 배틀 바니시를 대신하면 【ランサー】는 없다", "WXK04-068, 용어집: ランサー 例１", function(t)
  base(t, {"LoV"})
  local x = t:put(t:no("WXK04-068"), 0, "signi_center")
  local a = t:put(OPP, 1, "signi_center")
  t:single(a, EFFECT_UPDATE_POWER, 20000, 1)
  t:single(a, EFFECT_LANCER, 0, 1)
  t:begin(1, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  t:expect(until_hint(t, HINT_ATTACK_LRIG) or true)
  t:expect(t:is_in(x, 0, "signi_center") and t:count(0, "life_cloth") == 5, "남고, 크러시도 없다")
end)

case("羅星姫 レオニズ: 상대의 동결 시그니는 장을 떠나면 대신 트래시에", "WXEX1-30", function(t)
  base(t, {"リメンバ"})
  banisher(t, true)
  t:put(t:no("WXEX1-30"), 0, "signi_left")
  local x = t:put(OPP, 1, "signi_center")
  local p = t:put(BANISHER, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_SELECT) and t:answer(x))
  t:expect(until_hint(t, HINT_MAIN) or true)
  t:expect(t:is_in(x, 1, "trash"), "에나 대신 트래시")
end)

-- ── 사용 타이밍 더하기 ──

case("グレイブ・ラッシュ: 라이프 클로스가 2장 이하면 어택 페이즈에도 쓸 수 있다", "WX16-Re20", function(t)
  base(t)
  t:signi(909810, 1000, COLOR_BLACK, 1)
  local a = t:put(t:no("WX16-Re20"), 0, "lrig_deck")
  t:put(909810, 0, "ena")
  local life = t:cards(0, "life_cloth")
  for i = 1, 3 do t:move(life[i], 0, "trash") end
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK) and t:action(ACT_USE, a) ~= nil, "라이프 2장: 어택 페이즈에도")
end)

case("ぶりっつあーや！: 어택 페이즈에 내 레벨이 낮으면 키를 낼 수 있다", "WXK08-005 FAQ 1", function(t)
  base(t)
  t:lrig(909811, 5, 11, {"タマ"}, COLOR_WHITE)
  t:move(t:center(1), 1, "lrig_trash")
  t:put(909811, 1, "lrig_center")
  local k = t:put(t:no("WXK08-005"), 0, "lrig_deck")
  t:add_coin(0, 2)
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK) and t:answer(t:action(ACT_KEY, k)), "어택 페이즈에 키")
  t:expect(until_hint(t, HINT_PRE_ATTACK) and t:is_in(k, 0, "key"))
end)

-- ── ベット 장수 고르기 ──

case("グレイブ・ディガー: 코인 2개 ベット → ① 코스트 《黒×3》 감소 + ② 한 번 더", "WX22-016 FAQ 1", function(t)
  base(t, {"グズ子"})
  t:signi(909812, 1000, COLOR_BLACK, 1)
  local a = t:put(t:no("WX22-016"), 0, "lrig_deck")
  for _ = 1, 6 do t:put(909812, 0, "ena") end
  t:put(OPP, 1, "signi_left")
  t:put(OPP, 1, "signi_center")
  t:add_coin(0, 2)
  main(t)
  t:expect(t:answer(t:action(ACT_USE, a)))
  t:expect(t:wait(HINT_BET) and #t:request().options == 3 and t:answer(2), "0~2개 중 2개")
  t:step()
  t:expect(t:answer(t:request().options[1]), "1개째: ①")
  t:step()
  t:expect(t:answer(t:request().options[2]), "2개째: ②")
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:coins(0) == 0 and t:count(0, "ena") == 3, "코인 2개와 《黒×3》만 냈다 " .. t:count(0, "ena"))
  t:expect(t:count(1, "signi_left") + t:count(1, "signi_center") == 0, "두 번 바니시")
end)

-- ── 「コストを支払わずに使用する」 ──

-- 【起】: 스펠 사용 코스트를 《無×1》 늘리고, 패의 스펠을 코스트 없이 쓴다
local FREEUSER = 909820
local SPELL1 = 909821
local function freeuser(t)
  t:card{cid = FREEUSER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(FREEUSER, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local up=Effect.CreateEffect(e:GetHandler())
    up:SetType(EFFECT_TYPE_FIELD)
    up:SetCode(EFFECT_REDUCE_COST)
    up:SetTargetRange(1,0)
    up:SetTarget(function(e2,x) return x:IsType(TYPE_SPELL) end)
    up:SetEnaCost("{C}")
    up:SetValue(-1)
    Duel.RegisterEffect(up,tp)
    local sp=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_SPELL) end,tp,LOCATION_HAND,0,nil):GetFirst()
    FREE=sp and Duel.UseFree(sp,tp) or false
  end)
  c:RegisterEffect(e1)
end]])
  t:card{cid = SPELL1, type = TYPE_SPELL, color = COLOR_WHITE, cost = "{W}{W}{W}"}
  t:script(SPELL1, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function() CAST=true end)
  c:RegisterEffect(e1)
end]])
end

case("UseFree: 왼쪽 위 코스트는 내지 않고 늘어난 코스트만 낸다", "WXEX2-14 FAQ 4", function(t)
  base(t)
  freeuser(t)
  local p = t:put(FREEUSER, 0, "signi_left")
  t:put(SPELL1, 0, "hand")
  t:put(WS, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("CAST") == true and t:count(0, "ena") == 0, "《無》 1장만 냈다")
end)

-- 선언(모드 고르기) 때 늘어난 코스트도 낸다. 낼 수 없으면 쓰지 못하고 멈추지 않는다
-- (WX19-002 FAQ: アイスフレイム・シュート를 ４つ 골라 코스트 없이 쓰면 《無》×４는 낸다. 셀프 플레이에서 ホーリー・グランドスラム으로 쓰다 낼 에나가 없어 멈췄다)
case("UseFree: 선언 때 늘어난 코스트를 낼 수 없으면 쓰지 않는다", "WX19-002 FAQ 1, WXDi-P10-007 FAQ", function(t)
  base(t)
  local USER, SPELL2 = 909830, 909831
  t:card{cid = USER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(USER, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local sp=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_SPELL) end,tp,LOCATION_HAND,0,nil):GetFirst()
    FREE=Duel.UseFree(sp,tp)
  end)
  c:RegisterEffect(e1)
end]])
  t:card{cid = SPELL2, type = TYPE_SPELL, color = COLOR_WHITE, cost = "{W}"}
  t:script(SPELL2, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDeclare(function(e,tp) Duel.SetUseCost(Duel.GetUseCost().."{C}{C}") end)
  e1:SetOperation(function() CAST=true end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(USER, 0, "signi_left")
  t:put(SPELL2, 0, "hand")
  t:put(WS, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN), "지불 요청에 갇히지 않는다")
  t:expect(t:global("CAST") == nil and t:global("FREE") == false and t:count(0, "hand") == 1 and t:count(0, "ena") == 1)
end)

-- 루리그: エクシード２ 【起】(EX에 적는다)
local EXLRIG = 909822
case("Duel.UseExceedFree: エクシード 능력을 엑시드·코스트 없이 쓴다", "WX21-Re04 FAQ 1", function(t)
  base(t)
  t:lrig(EXLRIG, 4, 11, {"タマ"}, COLOR_WHITE)
  t:script(EXLRIG, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_LRIG)
  e1:SetExceedCost(2)
  e1:SetEnaCost("{W}")
  e1:SetCountLimit(1)
  e1:SetOperation(function() EX=(EX or 0)+1 end)
  c:RegisterEffect(e1)
end]])
  t:card{cid = 909823, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909823, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) Duel.UseExceedFree(tp,nil,3) end)
  c:RegisterEffect(e1)
end]])
  t:move(t:center(0), 0, "lrig_trash")
  t:put(EXLRIG, 0, "lrig_center")
  local p = t:put(909823, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("EX") == 1, "아래 카드·《白》 없이 썼다")
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("EX") == 1, "《ターン１回》는 지킨다(FAQ 3)")
end)

-- ── 그 밖에 2차 ──

case("罠砲 タイマーボム: 크로스 상태였던 시그니가 떠나면 자신을 트래시에(떠나기 직전의 상태)", "WX08-025", function(t)
  base(t)
  local tb = t:put(t:no("WX08-025"), 0, "signi_right")
  local l = t:put(t:no("WD10-011"), 0, "signi_left")
  t:put(t:no("WD10-009"), 0, "signi_center")
  main(t)
  t:single(l, EFFECT_UPDATE_POWER, -30000, 1)
  t:expect(t:answer(t:action(ACT_END)))  -- 룰 처리로 l이 바니시된다
  t:expect(until_hint(t, HINT_PRE_ATTACK))
  t:expect(t:is_in(l, 0, "ena") and t:is_in(tb, 0, "trash"), "크로스였던 l이 떠나 타이머봄도 트래시")
end)

-- 【自】(FIELD): 어택이 끝날 때 어택한 카드가 장에 있으면 END에 더한다
local ENDPROBE = 909830
case("EVENT_ATTACK_END: 배틀이 끝난 뒤 그 어택의 종료 시에 트리거한다", "WX14-018 FAQ 3", function(t)
  base(t)
  t:card{cid = ENDPROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(ENDPROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp,eg) local x=eg:GetFirst() END=(END or "")..(x:IsLocation(LOCATION_SZONE) and "S" or "-")..(Duel.GetMatchingGroup(nil,1,LOCATION_SZONE,0,nil):GetCount()) end)
  c:RegisterEffect(e1)
end]])
  t:put(ENDPROBE, 0, "signi_left")
  local a = t:put(OPP, 0, "signi_center")
  t:put(WS, 1, "signi_center")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  t:expect(until_hint(t, HINT_ATTACK_SIGNI))
  t:expect(t:global("END") == "S0", "배틀로 정면을 바니시한 뒤 " .. tostring(t:global("END")))
end)

case("羅菌 ＰＭ: 상대의 감염 시그니는 업 페이즈에 업하지 않지만 효과로는 업한다", "WX19-077 FAQ 1", function(t)
  base(t)
  t:put(t:no("WX19-077"), 0, "signi_left")
  local x = t:put(OPP, 1, "signi_center")
  t:place_virus(1, "signi_center")
  t:set_flags(x, 1)  -- 다운
  t:begin(1, PHASE_UP)
  t:expect(until_hint(t, HINT_MAIN) and t:flags(x) % 2 == 1, "업 페이즈에 업하지 않는다")
end)

case("ピルルク ＴＥＬＯＳ: 패가 0장이면 루리그의 효과 데미지도 받지 않는다", "WXK03-001 FAQ 11", function(t)
  base(t)
  t:move(t:center(0), 0, "lrig_trash")
  t:put(t:no("WXK03-001"), 0, "lrig_center")
  t:lrig(909831, 4, 11, {"タマ"}, COLOR_WHITE)
  t:script(909831, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_LRIG)
  e1:SetOperation(function(e,tp) Duel.Damage(1-tp) end)
  c:RegisterEffect(e1)
end]])
  t:move(t:center(1), 1, "lrig_trash")
  local o = t:put(909831, 1, "lrig_center")
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN) and t:answer(t:action(ACT_ABILITY, o, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:count(0, "life_cloth") == 5, "크러시되지 않았다")
end)

case("惨之遊 †シガラヤキ†: 이 어택 페이즈에 내 시그니가 장에서 트래시에 놓였을 때만 －7000", "WX18-056 FAQ 1", function(t)
  base(t)
  local s = t:put(t:no("WX18-056"), 0, "signi_center")
  local o = t:put(OPP, 1, "signi_center")
  t:single(o, EFFECT_UPDATE_POWER, 10000, 0)
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(s))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(o))
  t:step()
  t:expect(t:power(o) == 13000, "트래시에 놓인 시그니가 없다: 그대로")
end)

case("カーニバル †ＭＡＩＳ†: 【マルチエナ】는 나온 순서로 정한다(뒤에 준 것은 남는다)", "WXK03-002 FAQ 1", function(t)
  base(t)
  t:card{cid = 909832, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909832, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) PAY=Duel.CanPayEna(tp,"{R}") end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(909832, 0, "signi_left")
  t:put(WS, 0, "ena")
  t:field(EFFECT_MULTI_ENA, 0, 0, LOCATION_ENA, 0)  -- MAIS보다 먼저
  t:move(t:center(1), 1, "lrig_trash")
  t:put(t:no("WXK03-002"), 1, "lrig_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("PAY") == false, "MAIS 전에 얻었다: 잃는다")
  t:field(EFFECT_MULTI_ENA, 0, 0, LOCATION_ENA, 0)  -- MAIS 뒤
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("PAY") == true, "MAIS 뒤에 얻었다: 가진다")
end)

case("カーニバル ＭＡＩＳ(WX19): 「新たに得られない」면 뒤에 「得る」로 준 【マルチエナ】도 잃고, 「持つ」는 나온 순서로", "WX19-002 FAQ 13", function(t)
  base(t)
  t:card{cid = 909833, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909833, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) PAY=Duel.CanPayEna(tp,"{R}") end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(909833, 0, "signi_left")
  t:put(WS, 0, "ena")
  t:move(t:center(1), 1, "lrig_trash")
  t:put(3034, 1, "lrig_center")
  t:field(EFFECT_MULTI_ENA, 0, 0, LOCATION_ENA, 0)  -- MAIS 뒤에 「得る」
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("PAY") == false, "뒤에 「得る」로 준 것도 잃는다")
  t:put(1236, 0, "signi_right")  -- 原槍 エナジェ: 「持つ」
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:global("PAY") == true, "MAIS 뒤의 「持つ」는 가진다")
end)

case("緑羅植 ユグドラ: 이미 장에 있는 무색 시그니는 룰 처리로 트래시", "WX14-017", function(t)
  base(t, {"緑子"})
  t:signi(909833, 1000, 0, 1)
  t:put(t:no("WX14-017"), 0, "signi_left")
  local x = t:put(909833, 0, "signi_center")
  local w = t:put(WS, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_END)) and until_hint(t, HINT_PRE_ATTACK))
  t:expect(t:is_in(x, 0, "trash") and t:is_in(w, 0, "signi_right"), "무색만 트래시")
end)

case("伍ノ遊姫王 ノポポン: 다운이어도 어택, 파워 10000마다 한 번, 파워는 30000까지(마지막에 자른다)", "WX22-022 FAQ 1·2·3", function(t)
  base(t, {"アイヤイ"}, nil, 5)
  local x = t:put(t:no("WX22-022"), 0, "signi_center")
  t:single(x, EFFECT_UPDATE_POWER, 20000, 0)
  t:expect(t:power(x) == 30000, "15000+20000 → 30000")
  t:single(x, EFFECT_UPDATE_POWER, -10000, 1)
  t:expect(t:power(x) == 25000, "15000+20000-10000 = 25000(FAQ 3)")
  t:set_flags(x, 1)  -- 다운
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(x), "다운이어도 어택한다")
  local again = 0
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_ATTACK_LRIG then break end
    if r.hint == HINT_ATTACK_SIGNI then
      for _, o in ipairs(r.options) do if o == x then again = again + 1 end end
      t:answer()
    elseif r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE then t:answer(t:action(ACT_END))
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(again == 1, "25000: 두 번까지 " .. again)
end)

case("忍の御頭 ハンゾウ: 효과 하나로 덱에서 3장 이상이면(따로 1장씩 3번이어도) 트리거한다", "WXK03-027 FAQ 2·3", function(t)
  base(t, {"カーニバル"})
  t:card{cid = 909841, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909841, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) for _=1,3 do Duel.SendToTrash(Duel.GetDecktopGroup(tp,1),REASON_EFFECT) end end)
  c:RegisterEffect(e1)
end]])
  t:put(t:no("WXK03-027"), 0, "signi_left")
  local p = t:put(909841, 0, "signi_right")
  local o = t:put(OPP, 1, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(o), "3장: 트리거")
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(o, 1, "ena"), "－5000으로 바니시")
end)

-- ── 그 밖에 3차 ──

case("PutOnField 5번째 인자: 【ライズ】를 무시하고 빈 시그니 존에 낸다", "WXK08-003 FAQ 1", function(t)
  base(t, {"リル"})
  t:card{cid = 909850, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909850, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(Card.HasRiseIcon,tp,LOCATION_TRASH,0,nil):GetFirst()
    if x then Duel.PutOnField(x,tp,true,false,true) end
  end)
  c:RegisterEffect(e1)
end]])
  local r = t:put(t:no("WD17-009"), 0, "trash")
  local p = t:put(909850, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:at(r) ~= "trash" and #t:under(r) == 0, "겹치지 않고 장에 " .. tostring(t:at(r)))
end)

case("紅蓮の使い魔 キマ: 이 턴 다음 【出】의 코스트 《赤×1》 감소", "WXK04-075 FAQ 2", function(t)
  base(t, {"LoV"})
  t:card{cid = 909851, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909851, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{R}")
  e1:SetOperation(function() FIRED=(FIRED or 0)+1 end)
  c:RegisterEffect(e1)
end]])
  local k = t:put(t:no("WXK04-075"), 0, "signi_left")
  local a = t:put(909851, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, k, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, a, "signi_center")))
  t:expect(t:wait(HINT_USE_TRIGGER) and t:answer(1), "《赤》이 없어도 발동할 수 있다")
  t:expect(until_hint(t, HINT_MAIN) and t:global("FIRED") == 1)
end)

case("「正面に加えてその両隣」: 정면이 비면 양옆과 배틀하고 데미지도 준다", "WXK04-070 FAQ 3", function(t)
  base(t)
  local a = t:put(WS, 0, "signi_center")
  t:single(a, EFFECT_ATTACK_BOTH_SIDES, 0, 0)
  t:single(a, EFFECT_UPDATE_POWER, 10000, 0)
  local l, r = t:put(OPP, 1, "signi_left"), t:put(OPP, 1, "signi_right")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  t:expect(until_hint(t, HINT_ATTACK_LRIG))
  t:expect(t:is_in(l, 1, "ena") and t:is_in(r, 1, "ena") and t:count(1, "life_cloth") == 4, "양옆 바니시 + 데미지")
end)

case("幻怪 トレント: 「右のシグニゾーン」은 존 이름. 자신이 거기 있어도 ＋4000", "WXK10-078 FAQ 1", function(t)
  base(t, {"緑子"})
  local x = t:put(t:no("WXK10-078"), 0, "signi_center")
  local p0 = t:power(x)
  t:move(x, 0, "signi_right")
  t:expect(t:power(x) == p0 + 4000, "오른쪽 존: " .. t:power(x))
end)

case("Duel.LoseGranted: 그때 효과로 얻어 있던 키워드는 잃고, 뒤에 얻은 것은 가진다", "SPK01-13 FAQ 4·5", function(t)
  base(t)
  t:card{cid = 909852, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909852, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do Duel.LoseGranted(x) end end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(909852, 0, "signi_left")
  local x = t:put(OPP, 1, "signi_center")
  t:field(EFFECT_LANCER, 0, 1, LOCATION_SZONE, 0)  -- 상대의 【常】처럼: 그 시그니들이 【ランサー】を得る
  t:expect(t:keyword(x, EFFECT_LANCER))
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  t:expect(not t:keyword(x, EFFECT_LANCER), "잃는다")
  t:single(x, EFFECT_LANCER, 0, 1)
  t:expect(t:keyword(x, EFFECT_LANCER), "뒤에 얻은 것은 가진다(FAQ 5)")
end)

case("驚天動地: 빈 상대 시그니 존에 어택하면 정면에 있는 것처럼 데미지", "WX16-021 FAQ 1", function(t)
  base(t)
  local a = t:put(WS, 0, "signi_center")
  t:single(a, EFFECT_ATTACK_ZONE, 0, 0)
  t:put(OPP, 1, "signi_center")
  t:field(EFFECT_EMPTY_ZONE_DAMAGE, 0, 0, 1, 0)
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1), "정면 말고 다른 존에")
  t:expect(t:wait(HINT_ZONE) and t:answer(t:request().options[1]))
  t:expect(until_hint(t, HINT_ATTACK_LRIG))
  t:expect(t:count(1, "life_cloth") == 4, "데미지 " .. t:count(1, "life_cloth"))
end)

case("ママ♥４ MODE２ カンニング: 붙인 시그니가 떠나면 공개해 패에, 같은 레벨의 상대 시그니를 바니시", "WX16-003 FAQ 7", function(t)
  base(t)
  t:move(t:center(0), 0, "lrig_trash")
  local lc = t:put(t:no("WX16-003"), 0, "lrig_center")
  t:add_coin(0, 1)
  local host = t:put(WS, 0, "signi_center")
  local x = t:put(WS, 0, "hand")
  local o = t:put(OPP, 1, "signi_left")
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK) and t:answer(t:action(ACT_ABILITY, lc, 0)))
  t:expect(t:wait(HINT_TARGET) and t:answer(host))
  t:expect(t:wait(HINT_SELECT) and t:answer(x), "붙일 패")
  t:expect(t:wait(HINT_PRE_ATTACK) and t:at(x) == "signi_center" and not t:face_up(x), "뒷면으로 붙었다")
  t:single(host, EFFECT_UPDATE_POWER, -5000, 1)
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(until_hint(t, HINT_TARGET) and t:answer(o), "공개된 레벨 1 시그니: 같은 레벨 대상")
  t:step()
  t:expect(t:is_in(x, 0, "hand") and t:is_in(o, 1, "ena"), "패로 돌아오고 상대 시그니 바니시 ")
end)

-- ── 목록 밖 근사 ──

case("弩中砲 グスタフト: 「ドーラの右 かつ ドスラフの左」는 둘 다 채워야 크로스(채우면 3체 모두)", "WX13-031 FAQ 1, WX13-045 FAQ", function(t)
  base(t)
  local g = t:put(t:no("WX13-031"), 0, "signi_center")
  local d = t:put(t:no("WX13-045"), 0, "signi_left")
  t:expect(t:cross(g) == false, "ドーラ만: 크로스가 아니다")
  local r = t:put(t:no("WX13-046"), 0, "signi_right")
  t:expect(t:cross(g) and t:cross(d) and t:cross(r), "3체 모두 크로스")
end)

case("紡ぐ者: 이 루리그로는 타입을 무시하고 그로우, 레벨 5 시그니의 한정 조건을 무시", "WX14-003 FAQ 1·2", function(t)
  base(t, {"タマ"}, nil, 4)
  local n = t:put(t:no("WX14-003"), 0, "lrig_deck")
  t:card{cid = 909860, power = 1000, level = 5, color = COLOR_WHITE, limit_cond = {"ピルルク"}}
  local s5 = t:put(909860, 0, "hand")
  for _ = 1, 5 do t:put(WS, 0, "ena") end
  t:begin(0, PHASE_GROW)
  t:expect(t:wait(HINT_GROW) and t:answer(n), "＜タマ＞에서 그로우")
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(n, 0, "lrig_center"))
  t:expect(t:action(ACT_PLAY, s5, "signi_center") ~= nil, "레벨 5는 한정 조건을 무시")
end)

case("彫心鏤骨: アンコール 코스트로 ＜美巧＞를 버리면 루리그 덱에 돌아간다", "WX14-016 FAQ 1", function(t)
  base(t, {"アン"})
  t:card{cid = 909861, power = 1000, level = 1, classes = {"精像：美巧"}, color = COLOR_WHITE}
  t:signi(909862, 1000, COLOR_GREEN, 1)
  local a = t:put(t:no("WX14-016"), 0, "lrig_deck")
  local b = t:put(909861, 0, "hand")
  for _ = 1, 2 do t:put(909862, 0, "ena") end
  t:put(WS, 0, "ena")
  local o = t:put(OPP, 1, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, a)))
  t:expect(t:wait(HINT_ENCORE) and t:answer(1), "アンコール")
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(b, 0, "trash") and t:is_in(a, 0, "lrig_deck") and t:is_in(o, 1, "hand"), "버리고 효과, 루리그 덱으로")
end)

case("フリーダム団 ワイルドライガー: 덱을 「探す」 동안 공개하고 《青》《無》를 내면 패에", "WXK06-029 FAQ 1", function(t)
  base(t)
  t:signi(909863, 1000, COLOR_BLUE, 1)
  t:card{cid = 909864, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909864, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) aux.SearchToHand(tp,function(x) return false end,1) end)
  c:RegisterEffect(e1)
end]])
  local w = t:put(t:no("WXK06-029"), 0, "main_deck")
  t:put(909863, 0, "ena")
  t:put(909863, 0, "ena")
  local p = t:put(909864, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)))
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1), "공개할까")
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(w, 0, "hand") and t:count(0, "ena") == 0)
end)

case("糾う者: 그로우 코스트 「or キー」는 내 키 1장을 장에서 루리그 트래시에 두는 것", "WXK09-001 그로우 코스트(사용자 확인)", function(t)
  base(t)
  local n = t:put(t:no("WXK09-001"), 0, "lrig_deck")
  local k = t:put(t:no("WXK04-005"), 0, "key")
  t:begin(0, PHASE_GROW)
  t:expect(t:wait(HINT_GROW) and t:answer(n), "에나 없이 키로 그로우할 수 있다")
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(n, 0, "lrig_center") and t:is_in(k, 0, "lrig_trash"))
end)

case("糾う者: 에나도 낼 수 있으면 키를 쓸지 고른다(안 쓰면 에나 5장)", "WXK09-001 그로우 코스트(사용자 확인)", function(t)
  base(t)
  local n = t:put(t:no("WXK09-001"), 0, "lrig_deck")
  local k = t:put(t:no("WXK04-005"), 0, "key")
  for _ = 1, 5 do t:put(WS, 0, "ena") end
  t:begin(0, PHASE_GROW)
  t:expect(t:wait(HINT_GROW) and t:answer(n))
  t:expect(t:wait(HINT_SCRIPT) and t:answer(0), "키를 쓸까: 아니오")
  t:expect(until_hint(t, HINT_MAIN) and t:is_in(n, 0, "lrig_center") and t:is_in(k, 0, "key") and t:count(0, "ena") == 0)
end)

case("サーバント G: 「能力が同じ」는 텍스트가 모두 같은 시그니(능력 없는 시그니끼리도), 섞으면 안 된다", "WXK05-029 FAQ 2·3·4", function(t)
  base(t)
  local g = t:put(t:no("WXK05-029"), 0, "signi_center")
  local v = {t:put(t:no("WD01-013"), 0, "main_deck"), t:put(t:no("WD01-012"), 0, "main_deck"), t:put(t:no("WD01-010"), 0, "main_deck"), t:put(t:no("WX01-053"), 0, "main_deck")}
  local o = t:put(t:no("WD01-017"), 0, "main_deck")  -- サーバント Ｏ(레벨 1, 【ガード】)
  t:put(WS, 0, "ena")
  t:put(WS, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, g, 0)))
  t:expect(t:wait(HINT_SELECT), "고르기")
  t:expect(not t:answer({o, v[2], v[3], v[4]}), "サーバント Ｏ와 능력 없는 시그니는 능력이 다르다")
  t:expect(t:answer({v[1], v[2], v[3], v[4]}), "능력 없는 레벨 1~4")
  t:expect(until_hint(t, HINT_MAIN))
  for _, x in ipairs(v) do t:expect(t:is_in(x, 0, "hand")) end
  t:expect(t:is_in(o, 0, "main_deck"))
end)

-- 다음 턴의 p의 메인 페이즈까지 넘긴다(그 밖의 요청은 첫 선택지, 메인·어택은 끝낸다)
local function next_main(t, p)
  local from = t:turn_player()
  local turned = false
  for _ = 1, 120 do
    t:step()
    local r = t:request()
    if not r then return false end
    turned = turned or t:turn_player() ~= from
    if turned and r.hint == HINT_MAIN and t:turn_player() == p then return true end
    if r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE then t:answer(t:action(ACT_END))
    else t:answer(r.options[1]) end
  end
  return false
end

case("救念の記憶 リル: 「オーネスト」는 앞 턴에 발동한 コイン技의 효과를 이 턴 동안 멈춘다(ブラインド의 【シャドウ】를 잃는다)", "WX16-002 FAQ 3·4", function(t)
  base(t)
  local lil = t:put(t:no("WX16-002"), 0, "lrig_center")
  local nana = t:put(t:no("WX15-004"), 1, "lrig_center")
  local x = t:put(OPP, 1, "signi_center")
  t:add_coin(1, 2)
  t:add_coin(0, 2)
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, nana, 0)), "ブラインド")
  t:expect(next_main(t, 0), "내 턴")
  t:expect(t:keyword(x, EFFECT_SHADOW), "ブラインド: 【シャドウ】")
  t:expect(t:answer(t:action(ACT_ABILITY, lil, 0)), "オーネスト")
  t:expect(t:wait(HINT_MAIN) and not t:keyword(x, EFFECT_SHADOW), "무효: 【シャドウ】를 잃는다")
end)

case("救念の記憶 リル: 앞 턴의 カンニング를 무효로 하면 붙은 카드는 남고, 그 시그니가 떠나면 패가 아니라 트래시로", "WX16-002 FAQ 4", function(t)
  base(t)
  t:move(t:center(0), 0, "lrig_trash")
  local lc = t:put(t:no("WX16-003"), 0, "lrig_center")
  local lil = t:put(t:no("WX16-002"), 1, "lrig_center")
  t:add_coin(0, 1)
  t:add_coin(1, 2)
  local host = t:put(WS, 0, "signi_center")
  local x = t:put(WS, 0, "hand")
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK) and t:answer(t:action(ACT_ABILITY, lc, 0)))
  t:expect(t:wait(HINT_TARGET) and t:answer(host))
  t:expect(t:wait(HINT_SELECT) and t:answer(x), "붙일 패")
  t:expect(next_main(t, 1), "상대 턴")
  t:expect(t:answer(t:action(ACT_ABILITY, lil, 0)), "オーネスト")
  t:expect(t:wait(HINT_MAIN) and t:at(x) == "signi_center", "붙은 카드는 그대로")
  t:single(host, EFFECT_UPDATE_POWER, -5000, 1)
  t:expect(t:answer(t:action(ACT_END)))
  t:step()
  t:expect(t:is_in(host, 0, "ena") and t:is_in(x, 0, "trash"), "바니시: 붙은 카드는 패로 돌아오지 않는다")
end)

case("SetCard: 「カード名に《X》を含む」는 카드 데이터의 카드군 코드(c:IsSetCard)", "tools/setcodes.json, 유프로 SetCard", function(t)
  base(t)
  t:card{cid = 909900, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909900, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local r={}
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):Iter() do r[#r+1]=x:IsSetCard(SET_SERVANT) and "Y" or "N" end
    RES=table.concat(r)..(SET_SERVANT==0x24 and "" or "?"..tostring(SET_SERVANT))
  end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(909900, 0, "signi_left")
  t:put(t:no("WD01-017"), 0, "hand")  -- サーバント Ｏ
  t:put(WS, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN))
  local r = t:global("RES")
  t:expect(r == "YN" or r == "NY", "サーバント만 참: " .. tostring(r))
end)

case("反復する独自性 グリッド: 「デッキの一番上を公開する」도 1장 더. 宝具 ミカガミ는 ＜アーム＞ 2장이면 둘 다 패에", "WX06-033 FAQ 4", function(t)
  base(t, {"ユヅキ"})
  t:card{cid = 909910, power = 1000, level = 1, classes = {"精武：アーム"}, color = COLOR_RED}
  t:card{cid = 909911, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909911, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_REVEAL_PLUS)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end]])
  local a1 = t:put(909910, 0, "main_deck")
  local a2 = t:put(909910, 0, "main_deck")
  local grid = t:put(909911, 0, "signi_left")
  local m = t:put(t:no("WX02-030"), 0, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, grid, 0)) and until_hint(t, HINT_MAIN), "グリッドの効果")
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)))
  t:expect(t:wait(HINT_SCRIPT) and t:answer(1), "1장 더 공개할까")
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(a1, 0, "hand") and t:is_in(a2, 0, "hand"), "둘 다 패에")
end)

-- ── 코어 근사 정리(API 3.5) ──

local RULER, GUARDER, PLAIN = 909900, 909901, 909902

-- 장에 있는 동안 주인에게 code 효과를 주는 시그니(extra는 Lua 문장으로 덧붙인다)
local function ruler(t, code, extra)
  t:card{cid = RULER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(RULER, ([[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(%d)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetValue(1)
  %s
  c:RegisterEffect(e1)
end]]):format(code, extra or ""))
end

-- 에나 지불 요청에만 답한다(다음 결정에서 멈춘다)
local function pay_through(t)
  t:step()
  for _ = 1, 10 do
    local r = t:request()
    if not r or r.hint ~= HINT_PAY_ENA then return end
    t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
    t:step()
  end
end

-- 상대(1)가 센터 루리그 어택을 받고 가드 요청까지 간다
local function lrig_attack(t)
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_LRIG) and t:answer(t:center(0)))
end

case("EFFECT_GUARD_COST(GUARD_COST_TAX): 가드하면 패 1장을 더 버리거나 《無》를 낸다", "WXDi-P05-005", function(t)
  for _, pay in ipairs{false, true} do
    base(t)
    t:card{cid = GUARDER, power = 1000, level = 1, color = COLOR_RED, guard = 1}
    ruler(t, EFFECT_GUARD_COST, "e1:SetLabel(GUARD_COST_TAX)")
    t:put(RULER, 1, "signi_left")
    local g = t:put(GUARDER, 1, "hand")
    local x = t:put(OPP, 1, "hand")
    local e = t:put(OPP, 1, "ena")
    lrig_attack(t)
    t:expect(t:wait(HINT_GUARD) and t:answer(g))
    t:expect(t:wait(HINT_DISCARD) and t:request().min == 0, "패냐 《無》냐")
    if pay then t:answer() else t:answer(x) end
    pay_through(t)
    t:expect(t:is_in(g, 1, "trash") and t:count(1, "life_cloth") == 5, "가드했다")
    if pay then t:expect(t:is_in(x, 1, "hand") and not t:is_in(e, 1, "ena"), "《無》를 냈다")
    else t:expect(t:is_in(x, 1, "trash") and t:is_in(e, 1, "ena"), "패를 버렸다") end
  end
end)

case("EFFECT_GUARD_COST(GUARD_COST_TAX): 더 버릴 패도 《無》도 없으면 가드할 수 없다", "WXDi-P05-005", function(t)
  base(t)
  t:card{cid = GUARDER, power = 1000, level = 1, color = COLOR_RED, guard = 1}
  ruler(t, EFFECT_GUARD_COST, "e1:SetLabel(GUARD_COST_TAX)")
  t:put(RULER, 1, "signi_left")
  t:put(GUARDER, 1, "hand")
  lrig_attack(t)
  t:expect(until_hint(t, HINT_MAIN) and t:count(1, "life_cloth") == 4, "가드 없이 크러시 " .. t:count(1, "life_cloth"))
end)

case("EFFECT_GUARD_COST(GUARD_COST_BY_THREE): 가드 아이콘 대신 패 3장으로 가드한다(2장은 안 된다)", "WXDi-P06-006 FAQ 1", function(t)
  base(t)
  ruler(t, EFFECT_GUARD_COST, "e1:SetLabel(GUARD_COST_BY_THREE)")
  t:put(RULER, 1, "signi_left")
  local h = {t:put(OPP, 1, "hand"), t:put(OPP, 1, "hand"), t:put(OPP, 1, "hand")}
  lrig_attack(t)
  t:expect(t:wait(HINT_GUARD) and #t:request().options == 3, "패 전부가 후보")
  t:expect(not t:answer(h[1], h[2]), "2장은 거부")
  t:expect(t:answer(h[1], h[2], h[3]))
  t:expect(until_hint(t, HINT_MAIN) or true)
  t:expect(t:count(1, "life_cloth") == 5 and t:count(1, "trash") == 3, "가드했다")
end)

case("EFFECT_COST_RECOLOR: 다음 스펠의 색 코스트 하나를 《無》로 내고 한 번 쓰면 사라진다", "WXDi-P06-066 FAQ 2", function(t)
  base(t)
  for _, on in ipairs{false, true} do
    base(t)
    ruler(t, EFFECT_COST_RECOLOR, "e1:SetProperty(EFFECT_FLAG_NEXT_USE)")
    t:card{cid = SPELL1, type = TYPE_SPELL, color = COLOR_WHITE, cost = "{W}"}
    t:script(SPELL1, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function() CAST=(CAST or 0)+1 end)
  c:RegisterEffect(e1)
end]])
    local a = t:put(SPELL1, 0, "hand")
    local b = t:put(SPELL1, 0, "hand")
    t:put(OPP, 0, "ena")
    t:put(OPP, 0, "ena")
    if on then t:put(RULER, 0, "signi_left") end
    main(t)
    if not on then
      t:expect(not t:action(ACT_USE, a), "효과 없이는 《白》를 못 낸다")
    else
      t:expect(t:answer(t:action(ACT_USE, a)) and until_hint(t, HINT_MAIN))
      t:expect(t:global("CAST") == 1 and t:count(0, "ena") == 1, "적색 에나로 냈다")
      t:expect(not t:action(ACT_USE, b), "한 번만")
    end
  end
end)

local ATT, BURST, MOVER, PIECE1, CUT = 909903, 909904, 909905, 909906, 909907

case("Duel.SetBurstCost(상대가 낸다): 상대가 라이프 버스트를 쓰겠다고 고른 뒤 《無》《無》를 내면 발동하지 않는다", "WXDi-P06-001 FAQ 2", function(t)
  for _, veto in ipairs{false, true} do
    base(t)
    t:card{cid = ATT, power = 5000, level = 1, color = COLOR_WHITE}
    t:script(ATT, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp) Duel.SetBurstCost(Duel.GetLifetopGroup(1-tp,1):GetFirst(),"{C}{C}",tp) end)
  c:RegisterEffect(e1)
end]])
    t:card{cid = BURST, power = 1000, level = 1, color = COLOR_RED, burst = 1}
    t:script(BURST, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function(e,tp) BURST=true end)
  c:RegisterEffect(e1)
end]])
    local a = t:put(ATT, 0, "signi_left")
    t:put(WS, 0, "ena")
    t:put(WS, 0, "ena")
    local b = t:put(BURST, 1, "life_cloth")
    t:begin(0, PHASE_ATTACK)
    local ena0 = t:count(0, "ena")
    t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
    t:expect(until_hint(t, HINT_LIFEBURST) and t:request().player == 1 and t:answer(1))
    t:expect(t:wait(HINT_SCRIPT) and t:request().player == 0, "고른 뒤에 묻는다")
    t:answer(veto and 1 or 0)
    pay_through(t)
    t:expect(t:global("BURST") == (not veto or nil) and t:is_in(b, 1, "ena"), "발동 " .. tostring(t:global("BURST")))
    t:expect(t:count(0, "ena") == ena0 - (veto and 2 or 0), "《無》《無》 " .. ena0 .. "→" .. t:count(0, "ena"))
  end
end)

case("EVENT_ENA_LEFT: 에나의 카드가 다른 영역으로 옮겨질 때마다(에나 차지는 아니다)", "WXDi-P06-038 FAQ 1", function(t)
  base(t)
  t:card{cid = MOVER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(MOVER, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ENA_LEFT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep) return ep==tp end)
  e1:SetOperation(function() LEFT=(LEFT or 0)+1 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetRange(LOCATION_SZONE)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    Duel.SendToHand(Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil))
  end)
  c:RegisterEffect(e2)
end]])
  local m = t:put(MOVER, 0, "signi_left")
  t:put(WS, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)) and until_hint(t, HINT_MAIN))
  t:expect(t:count(0, "ena") == 0 and t:global("LEFT") == 2, "2장 " .. tostring(t:global("LEFT")))
end)

case("EFFECT_ATTACK_DECLARE: 어택 선언에 붙어 「アタックしたとき」보다 먼저 처리한다", "WXDi-P05-069 (誤表記 수정 2021-08-27)", function(t)
  base(t)
  t:card{cid = ATT, power = 5000, level = 1, color = COLOR_WHITE}
  t:script(ATT, [[
local s,id=GetID()
function s.initial_effect(c)
  local d=Effect.CreateEffect(c)
  d:SetType(EFFECT_TYPE_SINGLE)
  d:SetCode(EFFECT_ATTACK_DECLARE)
  d:SetOperation(function() ORDER=(ORDER or "").."D" end)
  c:RegisterEffect(d)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function() ORDER=(ORDER or "").."T" end)
  c:RegisterEffect(e1)
end]])
  local a = t:put(ATT, 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a))
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) or true)
  t:expect(t:global("ORDER") == "DT", "순서 " .. tostring(t:global("ORDER")))
end)

case("TIMING_PIECE_CUTIN: 상대가 피스를 쓸 때 컷인해서 무효로 한다", "WXDi-P05-006 FAQ 1", function(t)
  base(t)
  t:card{cid = PIECE1, type = TYPE_PIECE, color = COLOR_WHITE, timing = TIMING_MAIN}
  t:script(PIECE1, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function() PIECE=true end)
  c:RegisterEffect(e1)
end]])
  t:card{cid = CUT, type = TYPE_PIECE, color = COLOR_RED, timing = TIMING_MAIN}
  t:script(CUT, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetCondition(function(e,tp) local x=Duel.GetCutinSpell(tp) return x and x:IsType(TYPE_PIECE) end)
  e1:SetOperation(function() if Duel.NegateSpell() then CUT=true end end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetCode(EFFECT_ADD_TIMING)
  e2:SetRange(LOCATION_LDECK)
  e2:SetValue(TIMING_PIECE_CUTIN)
  c:RegisterEffect(e2)
end]])
  for p = 0, 1 do
    t:put(LV, p, "lrig_assist_left")
    t:put(LV, p, "lrig_assist_right")
  end
  local pc = t:put(PIECE1, 0, "lrig_deck")
  local cut = t:put(CUT, 1, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, pc)))
  t:expect(t:wait(HINT_CUTIN) and t:request().player == 1, "상대에게 컷인 창")
  t:expect(t:answer(t:action(ACT_USE, cut)))
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:global("CUT") == true and t:global("PIECE") == nil, "무효")
end)

-- ── 이 턴에 덱에서 에나로 ──

-- キュウセン 어택 전에 시험 카드의 【起】로 덱(또는 패) 1장을 에나에 놓고 바로 트래시로 보낸다. 어택 뒤 대상 지정이 오면 true
local function kyusen(t, from_deck)
  base(t, {"アキノ"}, COLOR_GREEN)
  local PROBE = 909702
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_GREEN}
  local put = from_deck and "Duel.EnaCharge(tp,1)" or "Duel.SendToEna(Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil))"
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    ]] .. put .. [[

    Duel.SendToTrash(Duel.GetEnaPlacedThisTurn(tp),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
end]])
  local k = t:put(t:no("WXDi-P02-074"), 0, "signi_left")
  local p = t:put(PROBE, 0, "signi_right")
  t:put(OPP, 1, "signi_center")
  t:put(WS, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN), "1장을 에나에, 바로 트래시로")
  t:expect(t:count(0, "ena") == 0, "에나는 비었다")
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(k), "キュウセン 어택")
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r then return false end
    if r.hint == HINT_TARGET then return true end
    if r.hint == HINT_ATTACK_SIGNI then return false end
    t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
  end
  return false
end

case("幻水　キュウセン: 이 턴에 덱에서 에나로 옮겨진 카드는 그 뒤 에나를 떠나도 센다", "WXDi-P02-074 FAQ 1", function(t)
  t:expect(kyusen(t, true), "조건을 채워 대상을 고른다")
end)

case("幻水　キュウセン: 패에서 에나로 옮긴 카드는 세지 않는다", "WXDi-P02-074 텍스트: デッキから", function(t)
  t:expect(not kyusen(t, false), "대상 지정 없이 다음 어택")
end)

-- ── 효과 하나로 에나에 ──

case("VJ.WOLF　3rdVerse-ULT: 「効果１つによって…合計」는 효과 하나에 한 번(3장 에나 차지 두 번이면 두 번 다 업)", "SPDi43-13", function(t)
  base(t, {"WOLF"}, COLOR_GREEN)
  t:move(t:center(0), 0, "lrig_trash")
  local w = t:put(t:no("SPDi43-13"), 0, "lrig_center")
  local PROBE = 909703
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_GREEN}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    Duel.Down(Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil))
    Duel.EnaCharge(tp,3)
  end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(PROBE, 0, "signi_right")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, w, 1)) and until_hint(t, HINT_MAIN), "バイブスMAX: 【自】를 얻는다")
  for i = 1, 2 do
    t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN), i .. "번째: 다운 + 3장 에나 차지")
    t:expect(t:flags(w) & 1 == 0, i .. "번째도 업(효과 하나에 한 번만 트리거)")
  end
end)

-- ── 이 턴 어택 수 ──

-- 상대 어택 페이즈에 상대의 첫 어택 뒤 リル・祈祷의 아래 【出】를 처리하고, 상대가 다른 시그니로 두 번째 어택을 한다. 그 시그니가 바니시되면 true
local function rill(t)
  base(t)  -- 센터는 タマ(같은 루리그 타입이 둘이면 룰 처리 10으로 어시스트가 트래시에)
  local PROBE = 909704
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  local r = t:put(t:no("WXDi-P08-030"), 0, "lrig_assist_left")
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) return eg:GetFirst():GetControler()~=tp end)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(function(y) return y:IsType(TYPE_ASSIST_LRIG) end,tp,LOCATION_LRIGZONE,0,nil):GetFirst()
    Duel.FireTrigger(x,aux.Ability(]] .. t:no("WXDi-P08-030") .. [[,1))
  end)
  c:RegisterEffect(e1)
end]])
  t:put(PROBE, 0, "signi_right")
  for _ = 1, 3 do t:put(WS, 0, "ena") end
  local x = t:put(OPP, 1, "signi_left")
  local y = t:put(OPP, 1, "signi_right")
  t:begin(1, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(x), "첫 어택(이 뒤에 リル의 【出】)")
  -- 【出】을 쓰고 코스트 《無》×3을 낸다(「쓸까?」·「할까?」는 「예」), 두 번째 어택 고르기까지
  for _ = 1, 30 do
    t:step()
    local q = t:request()
    if not q or q.hint == HINT_ATTACK_SIGNI then break end
    if q.hint == HINT_SCRIPT or q.hint == HINT_USE_TRIGGER then t:answer(1) else t:answer(table.unpack(q.options, 1, math.max(q.min, 1))) end
  end
  t:expect(t:request() and t:request().hint == HINT_ATTACK_SIGNI and t:answer(y), "두 번째 어택")
  for _ = 1, 10 do
    t:step()
    if t:is_in(y, 1, "ena") then return true end
    local q = t:request()
    if not q or q.hint == HINT_ATTACK_SIGNI then break end
    t:answer(table.unpack(q.options, 1, math.max(q.min, 1)))
  end
  return t:is_in(y, 1, "ena")
end

case("リル・祈祷: 이 능력보다 먼저 한 상대 어택도 「二度目以降」에 센다", "WXDi-P08-030 FAQ 4", function(t)
  t:expect(rill(t), "두 번째 어택한 시그니가 바니시된다")
end)

-- ── 크러시한 카드 ──

case("Duel.Crush: 상대 시그니의 라이프 버스트로 크러시돼도 크러시한 카드는 그 시그니(장 밖)", "WXDi-P12-030 FAQ 1", function(t)
  base(t)
  local BURST, PROBE = 909705, 909706
  t:card{cid = BURST, power = 1000, level = 1, color = COLOR_RED, burst = 1}
  t:script(BURST, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function(e,tp) Duel.Crush(1-tp,1) end)
  c:RegisterEffect(e1)
end]])
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep) return ep==tp end)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetCrusher()
    CRUSHER = x and (x:GetCode() .. (x:IsType(TYPE_SIGNI) and " signi" or "") .. (x:GetControler()~=tp and " opp" or "")) or "nil"
  end)
  c:RegisterEffect(e1)
end]])
  t:put(PROBE, 0, "signi_left")
  local a = t:put(WS, 0, "signi_center")
  t:put(BURST, 1, "life_cloth")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a), "시그니 어택")
  t:expect(until_hint(t, HINT_LIFEBURST) and t:request().player == 1 and t:answer(1), "상대가 라이프 버스트를 쓴다")
  for _ = 1, 20 do
    t:step()
    local r = t:request()
    if not r or t:global("CRUSHER") then break end
    t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
  end
  t:expect(t:global("CRUSHER") == BURST .. " signi opp", "크러시한 카드: " .. tostring(t:global("CRUSHER")))
end)

-- ── 이 턴 체크 존 순서 ──

-- 메인 페이즈: (pre장 먼저 크러시) → エルドラ！オンステージ！의 【出】 → 내 라이프 3장을 한 번에 크러시. 내게 라이프 버스트를 묻는 횟수
local function eldora(t, pre)
  base(t)
  local PROBE = 909707
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    if ]] .. pre .. [[>0 then Duel.Crush(tp,]] .. pre .. [[) end
    local x=Duel.GetMatchingGroup(function(y) return y:IsType(TYPE_ASSIST_LRIG) end,tp,LOCATION_LRIGZONE,0,nil):GetFirst()
    Duel.FireTrigger(x,aux.Ability(]] .. t:no("WXDi-P12-036") .. [[,0))
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetRange(LOCATION_SZONE)
  e2:SetOperation(function(e,tp) Duel.Crush(tp,3) end)
  c:RegisterEffect(e2)
end]])
  t:put(t:no("WXDi-P12-036"), 0, "lrig_assist_left")
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN), "(먼저 크러시) + 【出】")
  t:expect(t:answer(t:action(ACT_ABILITY, p, 1)), "3장 한 번에 크러시")
  local n = 0
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then break end
    if r.hint == HINT_LIFEBURST and r.player == 0 then n = n + 1; t:answer(0)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  return n
end

case("エルドラ！オンステージ！: 한 번에 여러 장 크러시돼도 1·2장째는 라이프 버스트를 얻는다", "WXDi-P12-036", function(t)
  t:expect(eldora(t, 0) == 2, "1·2장째만")
end)

case("エルドラ！オンステージ！: 1·2장째는 이 턴 처음부터 센다", "WXDi-P12-036, 사용자 결정 2026-12-14", function(t)
  t:expect(eldora(t, 1) == 1, "효과 전에 1장 → 효과 뒤에는 2장째 하나만")
end)

-- ── 키워드를 얻었을 때 ──

-- アレキサンドライト + 시험 카드(【常】: 내 다른 시그니는 【ランサー】). how = "enter": 패의 시그니를 장에 낸다, "grant": 장의 시그니에 aux.GrantKeyword로 【アサシン】
-- アレキサンドライト가 「낼까?」를 묻는 횟수
local function alexandrite(t, how)
  base(t)
  local LORD, RED = 909708, 909709
  t:card{cid = RED, power = 1000, level = 1, color = COLOR_RED}
  t:card{cid = LORD, power = 1000, level = 1, color = COLOR_RED}
  t:script(LORD, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_LANCER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x~=e:GetHandler() and x:GetCode()==]] .. WS .. [[ end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetRange(LOCATION_SZONE)
  e2:SetOperation(function(e,tp)
    if ]] .. tostring(how == "enter") .. [[ then
      Duel.PutOnField(Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetFirst(),tp)
    else
      aux.GrantKeyword(e,Duel.GetMatchingGroup(function(x) return x:GetCode()==]] .. WS .. [[ end,tp,LOCATION_SZONE,0,nil):GetFirst(),EFFECT_ASSASSIN)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetRange(LOCATION_SZONE)
  e3:SetOperation(function() end)
  c:RegisterEffect(e3)
end]])
  t:put(t:no("WXDi-P04-035"), 0, "signi_left")
  local l = t:put(LORD, 0, "signi_center")
  if how == "enter" then t:put(WS, 0, "hand") else t:put(WS, 0, "signi_right") end
  t:put(RED, 0, "ena")
  t:put(RED, 0, "ena")
  main(t)
  -- 키워드 감시는 처음 돌 때 지금 상태만 기록한다(실제 대전은 준비 단계부터 돈다). 아무것도 안 하는 【起】로 한 번 돌린다
  t:expect(t:answer(t:action(ACT_ABILITY, l, 1)) and until_hint(t, HINT_MAIN), "감시 시작")
  t:answer(t:action(ACT_ABILITY, l, 0))
  local n = 0
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then break end
    if r.hint == HINT_SCRIPT and r.player == 0 then n = n + 1; t:answer(0)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  return n
end

case("羅輝石　アレキサンドライト: 【常】으로 【ランサー】를 주는 카드 아래로 새로 나온 시그니도 「得た」", "WXDi-P04-035, 용어집: 能力を新たに得られない", function(t)
  t:expect(alexandrite(t, "enter") == 1, "한 번 묻는다")
end)

case("羅輝石　アレキサンドライト: 효과로 「ターン終了時まで…を得る」도 한 번만 트리거", "WXDi-P04-035 FAQ 1", function(t)
  local n = alexandrite(t, "grant")
  t:expect(n == 1, "한 번 묻는다: " .. n)
end)

-- ── 「あなたの効果によって…２倍－」 ──

case("掌握の冥者　ハナレ: 2배는 내 효과의 －만(상대 자신의 효과로 건 －는 그대로)", "WXDi-P10-009 텍스트: あなたの効果によって", function(t)
  base(t)
  t:move(t:center(0), 0, "lrig_trash")
  t:put(t:no("WXDi-P10-009"), 0, "lrig_center")
  local MINE, THEIRS, X = 909710, 909711, 909712
  t:card{cid = X, power = 3000, level = 1, color = COLOR_RED}
  t:card{cid = MINE, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(MINE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    Duel.FireTrigger(Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst(),aux.Ability(]] .. t:no("WXDi-P10-009") .. [[,0))
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetRange(LOCATION_SZONE)
  e2:SetOperation(function(e,tp) aux.AddPower(e,Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):GetFirst(),-500) end)
  c:RegisterEffect(e2)
end]])
  t:card{cid = THEIRS, power = 1000, level = 1, color = COLOR_RED}
  t:script(THEIRS, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) return eg:GetFirst():GetControler()~=tp end)
  e1:SetOperation(function(e,tp)
    aux.AddPower(e,Duel.GetMatchingGroup(function(y) return y:GetCode()==]] .. X .. [[ end,tp,LOCATION_SZONE,0,nil):GetFirst(),-1000)
  end)
  c:RegisterEffect(e1)
end]])
  local m = t:put(MINE, 0, "signi_left")
  local x = t:put(X, 1, "signi_center")
  t:put(THEIRS, 1, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)) and until_hint(t, HINT_TARGET) and t:answer(x) and until_hint(t, HINT_MAIN), "ハナレ의 【出】: X를 대상으로")
  t:expect(t:answer(t:action(ACT_ABILITY, m, 1)) and until_hint(t, HINT_MAIN), "내 효과로 －500")
  t:expect(t:power(x) == 2000, "내 효과는 2배(－1000): " .. t:power(x))
  t:move(t:cards(1, "hand")[1], 1, "signi_left")
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(m), "어택(상대가 자기 X에 －1000)")
  for _ = 1, 20 do
    t:step()
    if t:power(x) ~= 2000 then break end
    local r = t:request()
    if not r or r.hint == HINT_ATTACK_SIGNI then break end
    t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
  end
  t:expect(t:power(x) == 1000, "상대 자신의 효과는 그대로(－1000): " .. t:power(x))
end)

-- ── 클래스 선언 ──

local ANGEL, ARMX = 909713, 909714
local SEIZOU_TENSHI = (SYS_SEIZOU << 16) | RACE_TENSHI

case("Duel.AnnounceClass: 찾기용은 種族만(＜天使＞), full이면 「：」 앞까지(＜精像：天使＞). 선택지는 이 대전의 클래스", "PR-Di027 FAQ, WX25-P1-058 FAQ 1, 용어집: クラス", function(t)
  base(t)
  t:card{cid = ANGEL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"精像：天使"}}
  local PROBE = 909715
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  for i,full in ipairs{false,true} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_SZONE)
    e1:SetOperation(function(e,tp) DECLARED=Duel.AnnounceClass(tp,full) end)
    c:RegisterEffect(e1)
  end
end]])
  t:put(ANGEL, 0, "signi_right")
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  for i, want in ipairs{RACE_TENSHI, SEIZOU_TENSHI} do
    t:expect(t:answer(t:action(ACT_ABILITY, p, i - 1)) and until_hint(t, HINT_CLASS), "선언 요청")
    local has = false
    for _, v in ipairs(t:request().options) do has = has or v == want end
    t:expect(has, "선택지에 " .. want)
    t:expect(t:answer(want) and until_hint(t, HINT_MAIN) and t:global("DECLARED") == want, "고른 클래스를 돌려준다")
  end
end)

case("コードラビリンス　タビノトビラ: 선언한 클래스(「：」 앞까지)로 바뀐다", "WX25-P1-058 FAQ 1", function(t)
  base(t)
  t:card{cid = ANGEL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"精像：天使"}}
  t:card{cid = ARMX, power = 3000, level = 1, color = COLOR_RED, classes = {"精武：アーム"}}
  t:put(t:no("WX25-P1-058"), 0, "signi_left")
  t:put(ANGEL, 0, "signi_right")
  local x = t:put(ARMX, 1, "signi_center")
  t:put(WS, 0, "ena")
  t:begin(0, PHASE_ATTACK)
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_PRE_ATTACK then break end
    if r.hint == HINT_TARGET then t:answer(x)
    elseif r.hint == HINT_SCRIPT then t:answer(1)
    elseif r.hint == HINT_CLASS then t:answer(SEIZOU_TENSHI)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  local st = t:card_state(x)
  t:expect(#st.classes == 1 and st.classes[1] == SEIZOU_TENSHI, "＜精像：天使＞만 가진다: " .. table.concat(st.classes, ","))
end)

-- ── 「次にシグニがアタックしたとき」 ──

case("EFFECT_NEGATE_NEXT_ATTACK label 1: 시그니 어택만 무효(루리그 어택은 그대로)", "WXDi-P02-079 텍스트: 次にシグニがアタックしたとき", function(t)
  base(t)
  local PROBE = 909716
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_GREEN}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Effect.CreateEffect(e:GetHandler())
    x:SetType(EFFECT_TYPE_FIELD)
    x:SetCode(EFFECT_NEGATE_NEXT_ATTACK)
    x:SetLabel(1)
    x:SetTargetRange(1,1)
    x:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(x,tp)
  end)
  c:RegisterEffect(e1)
end]])
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN), "다음 시그니 어택 무효")
  local life = t:count(1, "life_cloth")
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(), "시그니는 어택하지 않는다")
  t:expect(until_hint(t, HINT_ATTACK_LRIG) and t:answer(t:center(0)), "루리그 어택")
  t:expect(until_hint(t, HINT_ATTACK_LRIG) or true)
  t:expect(t:count(1, "life_cloth") == life - 1, "루리그 어택은 무효가 아니다: " .. t:count(1, "life_cloth"))
end)

-- ── 「あなたの能力か効果１つによって…参照する場合」 ──

case("パラダイスうちゅう: 레벨 1로 다루는 것은 내 효과가 참조할 때만(상대 효과는 원래 레벨)", "WXDi-P05-004 텍스트: あなたの能力か効果", function(t)
  base(t)
  local U, MINE, THEIRS = 909717, 909718, 909719
  t:card{cid = U, power = 10000, level = 3, color = COLOR_BLUE, classes = {"精羅：宇宙"}}
  t:card{cid = MINE, power = 1000, level = 1, color = COLOR_BLUE}
  t:script(MINE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    -- WXDi-P05-004의 효과와 같다
    local x=Effect.CreateEffect(e:GetHandler())
    x:SetType(EFFECT_TYPE_FIELD)
    x:SetCode(EFFECT_ANY_LEVEL)
    x:SetTargetRange(LOCATION_MDECK+LOCATION_TRASH,0)
    x:SetTarget(function(e2,y)
      local cp=Duel.GetChainPlayer()
      return (cp==nil or cp==tp) and y:IsSigni() and y:IsClass(0,RACE_UCHU) and y:GetLevel()<=3
    end)
    x:SetValue(1<<1)
    Duel.RegisterEffect(x,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetRange(LOCATION_SZONE)
  e2:SetOperation(function(e,tp)
    MINE_LV1=Duel.GetMatchingGroup(function(y) return y:GetCode()==]] .. U .. [[ end,tp,LOCATION_TRASH,0,nil):GetFirst():IsLevelBetween(1,1)
  end)
  c:RegisterEffect(e2)
end]])
  t:card{cid = THEIRS, power = 1000, level = 1, color = COLOR_RED}
  t:script(THEIRS, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) return eg:GetFirst():GetControler()~=tp end)
  e1:SetOperation(function(e,tp)
    THEIRS_LV1=Duel.GetMatchingGroup(function(y) return y:GetCode()==]] .. U .. [[ end,tp,0,LOCATION_TRASH,nil):GetFirst():IsLevelBetween(1,1)
  end)
  c:RegisterEffect(e1)
end]])
  local m = t:put(MINE, 0, "signi_left")
  t:put(THEIRS, 1, "signi_left")
  t:put(U, 0, "trash")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)) and until_hint(t, HINT_MAIN), "효과 등록")
  t:expect(t:answer(t:action(ACT_ABILITY, m, 1)) and until_hint(t, HINT_MAIN) and t:global("MINE_LV1") == true, "내 효과는 레벨 1로 다룰 수 있다")
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(m), "어택(상대 효과가 U를 본다)")
  for _ = 1, 20 do
    t:step()
    if t:global("THEIRS_LV1") ~= nil then break end
    local r = t:request()
    if not r then break end
    t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
  end
  t:expect(t:global("THEIRS_LV1") == false, "상대 효과는 원래 레벨 3: " .. tostring(t:global("THEIRS_LV1")))
end)

-- ── 「他のシグニより先にアタックしなければならない」 ──

case("コードアンシエンツ　イオナ//メモリア: 정면 시그니가 다른 시그니보다 먼저 어택한다", "WXDi-P06-042 FAQ 2", function(t)
  base(t)
  t:put(t:no("WXDi-P06-042"), 1, "signi_center")
  local f = t:put(WS, 0, "signi_center")
  local g = t:put(WS, 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI), "어택 고르기")
  local r = t:request()
  t:expect(#r.options == 1 and r.options[1] == f and r.min == 1, "정면 시그니만, 강제")
  t:expect(t:answer(f) and until_hint(t, HINT_ATTACK_SIGNI), "정면 시그니가 어택한 뒤")
  local has = false
  for _, v in ipairs(t:request().options) do has = has or v == g end
  t:expect(has, "다른 시그니도 어택할 수 있다")
end)

-- ── 「可能ならばこのシグニの正面に配置しなければならない」 ──

case("コードラビリンス　ギロッポン: 정면 배치에 코스트가 들면 강제가 아니라 다른 존에 놓을 수 있다", "WXDi-P03-043 FAQ 4", function(t)
  base(t)
  local PROBE = 909720
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local d=Duel.GetMatchingGroup(function(x) return x:GetCode()==]] .. OPP .. [[ end,tp,LOCATION_SZONE,0,nil):GetFirst()
    local z=d:GetZone()
    Duel.SendToTrash(d,REASON_EFFECT)
    local x=Effect.CreateEffect(e:GetHandler())
    x:SetType(EFFECT_TYPE_FIELD)
    x:SetCode(EFFECT_ZONE_LOCK)
    x:SetTargetRange(1,0)
    x:SetValue(z)
    x:SetEnaCost("{C}{C}{C}{C}{C}")
    x:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(x,tp)
  end)
  c:RegisterEffect(e1)
end]])
  t:put(t:no("WXDi-P03-043"), 1, "signi_center")
  t:put(OPP, 0, "signi_center")
  local p = t:put(PROBE, 0, "signi_right")
  local h = t:put(WS, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN), "가운데(정면)에 《無》×5 잠금")
  t:expect(t:action(ACT_PLAY, h, "signi_left") ~= nil, "왼쪽 존에 낼 수 있다")
end)

-- ── 「場所を入れ替える」 ──

case("大装　タマ//メモリア: 공개한 시그니를 낼 수 없으면 아무것도 움직이지 않는다(같은 객체 그대로)", "WXDi-P08-037 FAQ 1", function(t)
  base(t)
  local BIG = 909721
  t:card{cid = BIG, power = 15000, level = 5, color = COLOR_WHITE}
  local a = t:put(t:no("WXDi-P08-037"), 0, "signi_left")
  local y = t:put(WS, 0, "signi_right")
  t:put(BIG, 0, "main_deck")
  local oid = t:oid(y)
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_ATTACK_SIGNI) and t:answer(a), "어택(덱 위 공개)")
  for _ = 1, 20 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_ATTACK_SIGNI then break end
    if r.hint == HINT_SCRIPT then t:answer(1)
    elseif r.hint == HINT_SELECT then t:answer(y)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(t:is_in(y, 0, "signi_right") and t:oid(y) == oid, "고른 시그니는 그대로(새 객체가 아니다)")
end)

-- ── 양쪽이 고른 뒤 낸다 ──

case("バン＝ビッグバン: 두 플레이어가 낼 시그니를 먼저 정한 뒤 존을 정해 낸다", "WXDi-P01-026 FAQ 1", function(t)
  base(t)
  local PROBE = 909722
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_HAND)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(function(y) return y:IsType(TYPE_ASSIST_LRIG) end,tp,LOCATION_LRIGZONE,0,nil):GetFirst()
    Duel.FireTrigger(x,aux.Ability(]] .. t:no("WXDi-P01-026") .. [[,0))
  end)
  c:RegisterEffect(e1)
end]])
  t:put(t:no("WXDi-P01-026"), 0, "lrig_assist_left")
  local p = t:put(PROBE, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)), "【出】")
  local seq = {}
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then break end
    seq[#seq + 1] = r.player .. ":" .. r.hint
    if r.hint == HINT_SELECT then t:answer(r.options[1]) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  -- 턴 플레이어(0)의 고르기 다음은 상대(1)의 고르기(존 고르기보다 먼저)
  local first0, first1, zone0 = nil, nil, nil
  for i, s in ipairs(seq) do
    if s == "0:" .. HINT_SELECT and not first0 then first0 = i end
    if s == "1:" .. HINT_SELECT and not first1 then first1 = i end
    if s == "0:" .. HINT_ZONE and not zone0 then zone0 = i end
  end
  t:expect(first0 and first1 and zone0 and first0 < first1 and first1 < zone0, "고르기 0 → 고르기 1 → 존 0: " .. table.concat(seq, " "))
end)

-- ── 다른 카드의 효과로 ──

case("Duel.UseAs: 그 동안은 그 카드의 효과(센터 루리그면 【シャドウ（ルリグ）】는 대상으로 못 한다)", "WX26-CP1-101 FAQ 2", function(t)
  base(t)
  local SH, PROBE = 909723, 909724
  t:card{cid = SH, power = 1000, level = 1, color = COLOR_RED}
  t:script(SH, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,x) return x and x:IsType(TYPE_LRIG) end)
  c:RegisterEffect(e1)
end]])
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  for i,as in ipairs{true,false} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_SZONE)
    e1:SetOperation(function(e,tp)
      if as then Duel.UseAs(Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()) end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,1,nil)
      Duel.UseAs(nil)
    end)
    c:RegisterEffect(e1)
  end
end]])
  local sh = t:put(SH, 1, "signi_left")
  t:put(OPP, 1, "signi_right")
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  for i, want in ipairs{false, true} do
    t:expect(t:answer(t:action(ACT_ABILITY, p, i - 1)) and until_hint(t, HINT_TARGET), "대상 고르기")
    local has = false
    for _, v in ipairs(t:request().options) do has = has or v == sh end
    t:expect(has == want, (want and "그냥 고르면 후보에 있다" or "센터 루리그의 효과면 후보에 없다"))
    t:expect(t:answer() and until_hint(t, HINT_MAIN))
  end
end)

case("SelectTarget: 범위에 LOCATION_UNDER를 넣으면 시그니 아래 카드도 후보", "WX24-P4-022 FAQ 2", function(t)
  base(t)
  local PROBE, BLUE = 909725, 909726
  t:card{cid = BLUE, power = 1000, level = 1, color = COLOR_BLUE}
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    Duel.SelectTarget(tp,function(y) return y:IsColor(COLOR_BLUE) end,tp,0,LOCATION_SIGNI+LOCATION_UNDER+LOCATION_SOUL+LOCATION_ACCE+LOCATION_ENA,0,1,nil)
  end)
  c:RegisterEffect(e1)
end]])
  local host = t:put(OPP, 1, "signi_center")
  local b = t:put(BLUE, 1, "hand")
  t:put_under(b, host)
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_TARGET), "대상 고르기")
  local has = false
  for _, v in ipairs(t:request().options) do has = has or v == b end
  t:expect(has, "아래 카드가 후보에 있다")
end)

case("クリムゾン・リボーン: 2장은 동시에 나와서 그 둘끼리는 【ライズ】할 수 없다", "WX24-P4-010 FAQ 1", function(t)
  base(t, nil, COLOR_RED)
  local R, B = 909727, 909728
  t:card{cid = R, power = 1000, level = 1, color = COLOR_RED}
  t:card{cid = B, power = 1000, level = 1, color = COLOR_BLACK}
  t:put(R, 0, "ena")
  t:put(B, 0, "ena")
  local w = t:put(WS, 0, "trash")
  local tm = t:put(t:no("WXDi-P05-033"), 0, "trash")
  local a = t:put(t:no("WX24-P4-010"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, a)), "クリムゾン・リボーン")
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then break end
    if r.hint == HINT_TARGET and r.max >= 2 then t:answer(w, tm)
    elseif r.hint == HINT_PAY_ENA then t:answer(table.unpack(t:cards(0, "ena"), 1, 2))
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(not t:is_in(w, 0, "trash"), "일반 시그니는 나온다")
  t:expect(t:is_in(tm, 0, "trash"), "【ライズ】 시그니는 나오지 못한다")
end)

-- ── 시그니 존 뒷면 층 ──

case("뒷면 층: 효과로 뒷면이 된 카드(LAYER_FACEDOWN)는 【シード】와 다른 층(같은 존에 같이, 開花 안 됨, OpenLayer로 앞면)", "용어집: 「効果で裏向きになったカード」·シード", function(t)
  base(t)
  local PROBE = 909729
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(function(y) return y:GetCode()==]] .. OPP .. [[ end,tp,LOCATION_SZONE,0,nil):GetFirst()
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetFirst()
    local z=x:GetZone()
    Duel.SetLayer(x,LAYER_FACEDOWN,tp,z)
    Duel.SetSeed(h,tp,z)
    local seeds=Duel.GetMatchingGroup(nil,tp,LOCATION_SEED,0,nil)
    local downs=Duel.GetMatchingGroup(nil,tp,LOCATION_FACEDOWN,0,nil)
    R = seeds:GetCount() .. downs:GetCount() .. (downs:GetFirst()==x and "x" or "?") .. (x:GetLayer() or "nil")
      .. (Duel.Bloom(x) and "B" or "-") .. (Duel.OpenLayer(x) and "O" or "-") .. (x:IsLocation(LOCATION_SIGNI) and "S" or "-")
      .. (Duel.GetLayerCard(z,LAYER_SEED)==h and "h" or "?")
  end)
  c:RegisterEffect(e1)
end]])
  t:put(OPP, 0, "signi_center")
  t:put(WS, 0, "hand")
  local p = t:put(PROBE, 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and until_hint(t, HINT_MAIN), "뒷면 + シード")
  t:expect(t:global("R") == "11x3-OSh", "シード 1·뒷면 1, 층 3, 開花 안 됨, OpenLayer로 시그니, シード는 그대로: " .. tostring(t:global("R")))
end)

-- ── 「このシグニが場を離れる場合、代わりに…してもよい」(EFFECT_LEAVE_GUARD label 3) ──

local function leave_probe(t, code)
  local PROBE = 909730
  t:card{cid = PROBE, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PROBE, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) ]] .. code .. [[ end)
  c:RegisterEffect(e1)
end]])
  return PROBE
end

case("コードラビリンス　アト//メモリア: 내 효과로 떠날 때도 「덱 맨 아래로 대신할까」를 묻는다(아니오면 그대로)", "WXDi-P08-046 텍스트: 場を離れる場合…してもよい", function(t)
  for _, yes in ipairs{true, false} do
    base(t)
    local a = t:put(t:no("WXDi-P08-046"), 0, "signi_center")
    local p = t:put(leave_probe(t, "Duel.SendToTrash(Duel.GetMatchingGroup(function(y) return y:GetCode()==" .. t:no("WXDi-P08-046") .. " end,tp,LOCATION_SZONE,0,nil),REASON_EFFECT)"), 0, "signi_left")
    main(t)
    t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_SCRIPT) and t:request().player == 0, "대신할지 묻는다")
    t:answer(yes and 1 or 0)
    until_hint(t, HINT_MAIN)
    t:expect(t:is_in(a, 0, yes and "main_deck" or "trash"), yes and "덱으로" or "그대로 트래시")
  end
end)

case("コードイート　オンタマ: 바니시가 아닌 이동(패로)도 대신한다. 시그니는 다운 상태로 남는다", "WXDi-P09-TK03A FAQ 2, 텍스트: 場を離れる場合", function(t)
  base(t)
  local w = t:put(WS, 0, "signi_center")
  local o = t:put(t:no("WXDi-P09-TK03A"), 0, "hand")
  t:attach(o, w, true)
  local p = t:put(leave_probe(t, "Duel.SendToHand(Duel.GetMatchingGroup(function(y) return y:GetCode()==" .. WS .. " end,tp,LOCATION_SZONE,0,nil),REASON_EFFECT)"), 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_SCRIPT) and t:request().player == 0, "대신할지 묻는다")
  t:answer(1)
  until_hint(t, HINT_MAIN)
  t:expect(t:is_in(w, 0, "signi_center") and t:flags(w) & 1 == 1, "다운 상태로 남는다")
  t:expect(t:is_in(o, 0, "exclude"), "オンタマ는 제외")
end)

case("羅植姫　ユキ//メモリア: 시그니가 있는 존에서 앞면으로 하면 둘 중 하나를 골라 트래시(이미 있던 쪽을 고르면 뒷면이던 쪽이 남는다)", "WXDi-P10-034 FAQ 2", function(t)
  base(t)
  t:put(t:no("WXDi-P10-034"), 0, "signi_center")
  t:put(WS, 0, "signi_left")
  t:put(WS, 0, "signi_right")
  t:begin(0, PHASE_ATTACK)
  t:expect(until_hint(t, HINT_MAIN) and t:turn_player() == 1, "상대 턴")
  local x, zone
  for _, z in ipairs{"signi_left", "signi_center", "signi_right"} do
    if t:layer(0, z, 3) then x, zone = t:layer(0, z, 3), z end
  end
  t:expect(x ~= nil, "뒷면으로 놓였다")
  t:expect(t:answer(t:action(ACT_END)) and until_hint(t, HINT_SCRIPT) and t:request().player == 0, "앞면으로 할까")
  t:answer(1)
  t:step()
  local r = t:request()
  t:expect(r and #r.options == 2 and r.player == 0, "둘 중 고른다")
  local drop = r.options[1] == x and r.options[2] or r.options[1]
  t:answer(drop)
  t:expect(until_hint(t, HINT_MAIN))
  t:expect(t:is_in(x, 0, zone) and t:layer(0, zone, 3) == nil, "뒷면이던 쪽이 앞면으로 남는다")
  t:expect(t:is_in(drop, 0, "trash"), "고른 쪽은 트래시")
end)

case("コードラビリンス　アト//メモリア: 코스트로 떠날 때도 묻는다(「効果によって」가 없는 「場を離れる場合」)", "WXDi-P08-046 텍스트, 사용자 결정 2026-12-14", function(t)
  base(t)
  local a = t:put(t:no("WXDi-P08-046"), 0, "signi_center")
  local p = t:put(leave_probe(t, "Duel.SendToTrash(Duel.GetMatchingGroup(function(y) return y:GetCode()==" .. t:no("WXDi-P08-046") .. " end,tp,LOCATION_SZONE,0,nil),REASON_COST)"), 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_SCRIPT) and t:request().player == 0, "대신할지 묻는다")
  t:answer(1)
  until_hint(t, HINT_MAIN)
  t:expect(t:is_in(a, 0, "main_deck"), "덱으로")
end)
