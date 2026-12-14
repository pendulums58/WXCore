-- 번외(PR-Di·SPDi) 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local WS, RS, US, OPP, BIG, LV4 = 200000, 200001, 200002, 101000, 102000, 300100

local function base(t)
  t:start{db = true, seed = 1}
  t:signi(WS, 1000, COLOR_WHITE, 1)
  t:signi(RS, 1000, COLOR_RED, 1)
  t:signi(US, 1000, COLOR_BLUE, 1)
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:signi(BIG, 15000, COLOR_RED, 4)
  t:lrig(LV4, 4, 11, {"タマ"}, COLOR_WHITE)
  t:fill(WS, 0, "main_deck", 15)
  t:fill(OPP, 1, "main_deck", 15)
  t:fill(WS, 0, "life_cloth", 5)
  t:fill(OPP, 1, "life_cloth", 5)
  t:put(LV4, 1, "lrig_center")
  t:put(LV4, 0, "lrig_center")
end

-- 메인 페이즈 요청까지: 발동은 「예」, 나머지는 앞에서부터 최소 개수
local function settle(t)
  for _ = 1, 100 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == HINT_MAIN and r.player == 0 then return r end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

local function main(t)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

case("ドロー・エンハンス: 2장 뽑는다", "PR-Di033", function(t)
  base(t)
  local arts = t:put(t:no("PR-Di033"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, arts)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(0, "hand") == 2, "패 " .. t:count(0, "hand"))
end)

case("断炎轢断: 상대 라이프 클로스 1장 크러시", "SPDi37-15", function(t)
  base(t)
  local arts = t:put(t:no("SPDi37-15"), 0, "lrig_deck")
  t:put(RS, 0, "ena")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, arts)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(1, "life_cloth") == 4, "라이프 " .. t:count(1, "life_cloth"))
end)

for _, v in ipairs{{"3색", {WS, RS, US}, true}, {"1색", {WS, WS, WS}, false}} do
  case("羅原　Ｇｅ: 코스트로 낸 카드의 색이 3종류 이상이면 12000 이상 바니시(" .. v[1] .. ")", "SPDi01-24 FAQ 2", function(t)
    base(t)
    local ge = t:put(t:no("SPDi01-24"), 0, "hand")
    local big = t:put(BIG, 1, "signi_left")
    for _, cid in ipairs(v[2]) do t:put(cid, 0, "ena") end
    main(t)
    t:expect(t:answer(t:action(ACT_PLAY, ge)))
    t:expect(settle(t), "메인 복귀")
    t:expect(t:count(0, "ena") == 0, "코스트 3장")
    t:expect(t:is_in(big, 1, "signi_left") ~= v[3], "바니시 " .. tostring(v[3]))
  end)
end

case("RANDOM BAD: 팀이 아니면 1장 뽑고 상대는 패 1장을 버린다", "SPDi01-47 FAQ 1", function(t)
  base(t)
  local sp = t:put(t:no("SPDi01-47"), 0, "hand")
  t:put(US, 0, "ena")
  t:put(OPP, 1, "hand")
  t:put(OPP, 1, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(0, "hand") == 1, "내 패 " .. t:count(0, "hand"))
  t:expect(t:count(1, "hand") == 1, "상대 패 " .. t:count(1, "hand"))
end)

case("ウィーアー　WIXOSS！: 상대가 악수하면 서로 3장, 안 하면 나만 1장 + 에나 차지", "PR-Di007", function(t)
  base(t)
  -- 피스는 루리그 3체일 때 쓴다
  t:put(LV4, 0, "lrig_assist_left")
  t:put(LV4, 0, "lrig_assist_right")
  local pc = t:put(t:no("PR-Di007"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, pc)))
  t:expect(settle(t), "메인 복귀")  -- 상대의 「예」(악수)
  t:expect(t:count(0, "hand") == 3 and t:count(1, "hand") == 3, "패 " .. t:count(0, "hand") .. "/" .. t:count(1, "hand"))
end)

-- 어택 페이즈의 첫 어택 요청까지(그 사이 요청은 「예」·앞에서부터)
local function to_attack(t)
  for _ = 1, 100 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if (r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG) and r.player == 0 then return r end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

for _, v in ipairs{{"쓰면", true, 0}, {"안 쓰면", false, 1}} do
  case("ゆかゆか☆さんさんきらきら: 상대가 《無》를 못 내면 상대 시그니의 【自】는 아무것도 안 한다(" .. v[1] .. ")", "SPDi43-01 FAQ 1", function(t)
    base(t)
    local TRIG = 250000
    t:signi(TRIG, 1000, COLOR_RED, 1)
    -- 어택 페이즈 개시 시마다 컨트롤러가 1장 뽑는 【自】
    t:script(TRIG, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end]])
    t:put(TRIG, 1, "signi_left")
    local lrig = t:put(t:no("SPDi43-01"), 0, "lrig_center")
    main(t)
    if v[2] then
      t:expect(t:answer(t:action(ACT_ABILITY, lrig)))
      t:expect(settle(t), "메인 복귀")
    end
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(to_attack(t), "어택 요청")
    t:expect(t:count(1, "hand") == v[3], "상대 패 " .. t:count(1, "hand"))
  end)
end

case("アンストッパブル　Dr.タマゴ: 공개한 시그니 레벨 합 3 이하면 4장 뽑는다", "SPDi43-25 FAQ 1", function(t)
  base(t)
  local lrig = t:put(t:no("SPDi43-25"), 0, "lrig_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, lrig)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:count(0, "hand") == 4, "패 " .. t:count(0, "hand"))
end)

-- ── 사용자 보고 버그(2026-12-11) ──

case("エルドラ×マークⅣ　ＨＹＰＥＲ: ＜水獣＞이 아닌 카드는 라이프 버스트를 얻지 않는다", "WXEX1-11 텍스트, 사용자 보고", function(t)
  base(t)
  t:put(t:no("WXEX1-11"), 0, "lrig_center")
  local CRUSH = 250001
  t:card{cid = CRUSH, type = TYPE_SPELL, color = COLOR_WHITE, cost = ""}
  t:script(CRUSH, [[
local s,id=GetID()
function s.initial_effect(c)
  local e=Effect.CreateEffect(c)
  e:SetType(EFFECT_TYPE_ACTIVATE)
  e:SetOperation(function(e,tp) Duel.Crush(tp,1) end)
  c:RegisterEffect(e)
end]])
  local sp = t:put(CRUSH, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  local asked = false
  for _ = 1, 30 do
    t:step()
    local r = t:request()
    if not r or (r.hint == HINT_MAIN and r.player == 0) then break end
    if r.hint == HINT_LIFEBURST then asked = true end
    t:answer(r.options[1])
  end
  t:expect(not asked, "라이프의 WS(＜水獣＞ 아님)는 라이프 버스트가 없다")
end)

case("緑弐ノ遊　スイングライド: 루리그가 크러시하면 업하지 않는다", "WX13-019 텍스트(「レゾナではないあなたのシグニ１体が」), 사용자 보고", function(t)
  base(t)
  -- 한정 조건 ＜アイヤイ＞(맞지 않으면 룰 처리로 루리그 덱에 돌아간다)
  t:lrig(300102, 4, 11, {"アイヤイ"}, COLOR_GREEN)
  local lrig = t:put(300102, 0, "lrig_center")
  local sw = t:put(t:no("WX13-019"), 0, "signi_left")
  -- 메인 페이즈에 내 시그니를 전부 다운하는 스펠
  local DOWN = 250002
  t:card{cid = DOWN, type = TYPE_SPELL, color = COLOR_WHITE, cost = ""}
  t:script(DOWN, [[
local s,id=GetID()
function s.initial_effect(c)
  local e=Effect.CreateEffect(c)
  e:SetType(EFFECT_TYPE_ACTIVATE)
  e:SetOperation(function(e,tp) for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do Duel.Down(x) end end)
  c:RegisterEffect(e)
end]])
  local sp = t:put(DOWN, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(settle(t), "메인 복귀")
  t:expect(t:flags(sw) & 1 == 1, "다운")
  t:expect(t:answer(t:action(ACT_END)))
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r then break end
    if r.player == 0 and r.hint == HINT_ATTACK_LRIG then t:answer(lrig) break end
    t:answer(r.options[1])
  end
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or t:count(1, "life_cloth") < 5 and r.player == 0 then break end
    t:answer(r.options[1])
  end
  t:expect(t:count(1, "life_cloth") == 4, "루리그가 1장 크러시: " .. t:count(1, "life_cloth"))
  t:expect(t:flags(sw) & 1 == 1, "스윙라이드는 다운 그대로")
end)

-- ── エルドラ×マークⅣ　ＨＹＰＥＲ로 발동시킨 라이프 버스트(2026-12-12 사용자 보고) ──

-- 엘도라의 【起】를 쓰고 요청에 답한다. pick(r) → 답(nil이면 첫 후보). 다음 내 메인까지
local function eldora_run(t, pick)
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or (r.hint == HINT_MAIN and r.player == 0) then break end
    local a = pick(r)
    if a then t:answer(a) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

case("エルドラ×マークⅣ　ＨＹＰＥＲ: 발동시킨 상대 카드의 라이프 버스트는 발동시킨 플레이어의 것(《アークゲイン》은 받지 않는다)",
     "WXEX1-11 FAQ 5(起動能力を使用したプレイヤーが発動), WD13-013 FAQ 1(対戦相手のライフバーストを受けない), 사용자 보고", function(t)
  base(t)
  local el = t:put(t:no("WXEX1-11"), 0, "lrig_center")
  t:add_coin(0, 1)
  local ramiel = t:put(t:no("WXEX1-29"), 1, "life_cloth")  -- 맨 위: 「対戦相手のシグニ１体を対象とし、それをトラッシュに置く」
  local arc = t:put(t:no("WD13-013"), 1, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, el, 0)))
  local targeted = false
  eldora_run(t, function(r)
    for _, o in ipairs(r.options) do
      if o == ramiel and r.player == 0 then return ramiel end
      if o == arc and r.player == 0 then targeted = true return arc end
    end
  end)
  t:expect(targeted, "《アークゲイン》을 대상으로 골랐다(대상은 된다)")
  t:expect(t:is_in(arc, 1, "signi_center"), "상대(발동시킨 플레이어)의 라이프 버스트 효과를 받지 않아 장에 남는다")
end)

case("エルドラ×マークⅣ　ＨＹＰＥＲ: 원래 라이프 버스트가 있는 ＜水獣＞은 발동시키면 둘 다, 얻은 것은 엘도라의 문장으로 보인다",
     "WXEX1-11 FAQ 2·8, 사용자 보고(둘 다 원래 문장으로 보임)", function(t)
  base(t)
  local el = t:put(t:no("WXEX1-11"), 0, "lrig_center")
  local dai = t:no("WD23-021-E")
  local life = t:put(dai, 0, "life_cloth")
  -- 크러시: 라이프 버스트 두 개를 따로 묻고, 설명이 다르다(얻은 것 = 엘도라 능력 줄 0)
  local CRUSH = 250002
  t:card{cid = CRUSH, type = TYPE_SPELL, color = COLOR_WHITE, cost = ""}
  t:script(CRUSH, [[
local s,id=GetID()
function s.initial_effect(c)
  local e=Effect.CreateEffect(c)
  e:SetType(EFFECT_TYPE_ACTIVATE)
  e:SetOperation(function(e,tp) Duel.Crush(tp,1) end)
  c:RegisterEffect(e)
end]])
  local sp = t:put(CRUSH, 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  local descs = {}
  eldora_run(t, function(r)
    if r.hint == HINT_LIFEBURST then descs[#descs + 1] = r.source_desc return 0 end  -- 묻기만 하고 발동하지 않는다
  end)
  local eldora_desc = t:no("WXEX1-11") * 32 + 16
  t:expect(#descs == 2 and descs[1] ~= descs[2], "두 번 묻고 문장이 다르다: " .. #descs)
  t:expect(descs[1] == eldora_desc or descs[2] == eldora_desc, "얻은 것은 엘도라의 문장")
  t:expect(life ~= nil)
end)

case("エルドラ×マークⅣ　ＨＹＰＥＲ: 【起】로 상대 라이프의 ＜水獣＞을 발동시키면 원래 것과 얻은 것 둘 다", "WXEX1-11 FAQ 8", function(t)
  base(t)
  local el = t:put(t:no("WXEX1-11"), 0, "lrig_center")
  local eldora_desc = t:no("WXEX1-11") * 32 + 16
  local d2 = t:put(t:no("WD23-021-E"), 1, "life_cloth")
  t:add_coin(0, 1)
  main(t)
  local hand0 = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_ABILITY, el, 0)))
  local mode = false
  eldora_run(t, function(r)
    for _, o in ipairs(r.options) do if o == d2 and r.player == 0 then return d2 end end
    if r.source_desc == eldora_desc then mode = true return r.options[1] end  -- 얻은 것의 「①カードを１枚引く」
  end)
  t:expect(mode, "얻은 라이프 버스트도 발동했다")
  t:expect(t:count(0, "hand") >= hand0 + 2, "원래 것(1~2장)과 얻은 것(1장)으로 뽑았다: " .. t:count(0, "hand") - hand0)
end)

case("救済の信徒 ハイティ: 【起】 루리그 덱의 아츠를 루리그 트래시에 두고 상대 라이프 클로스 1장을 트래시에", "PR-Di094 카드 텍스트", function(t)
  base(t)
  local h = t:put(t:no("PR-Di094"), 0, "lrig_center")
  local arts = t:put(t:no("PR-Di033"), 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:expect(settle(t))
  t:expect(t:is_in(arts, 0, "lrig_trash") and t:count(1, "life_cloth") == 4 and t:count(1, "trash") == 1)
  t:expect(t:action(ACT_ABILITY, h, 0) == nil, "《ゲーム１回》")
end)

case("別離の離別 ふたせ＝サード: 【起】 5장 뽑고, 어택 페이즈 개시 시 버린 3장당 시그니 1체가 【アサシン】", "PR-Di098 카드 텍스트", function(t)
  base(t)
  local f = t:put(t:no("PR-Di098"), 0, "lrig_center")
  local a = t:put(WS, 0, "signi_left")
  local b = t:put(WS, 0, "signi_center")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, f, 0)))
  t:expect(settle(t))
  t:expect(t:count(0, "hand") == 5)
  t:expect(t:answer(t:action(ACT_END)))
  local discarded = false
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or (r.player == 0 and (r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_PRE_ATTACK)) then break end
    if r.player == 0 and not discarded and r.min == 0 and r.max >= 5 then
      discarded = true
      t:expect(t:answer(table.unpack(r.options, 1, 5)))  -- 5장 → 1체
    else
      t:expect(t:answer(table.unpack(r.options, 1, math.max(r.min, 1))))
    end
  end
  t:expect(discarded and t:count(0, "hand") == 0)
  t:expect((t:keyword(a, EFFECT_ASSASSIN) and 1 or 0) + (t:keyword(b, EFFECT_ASSASSIN) and 1 or 0) == 1)
end)
