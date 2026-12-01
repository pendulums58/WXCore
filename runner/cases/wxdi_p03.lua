-- WXDi-P03 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- 【出】: 상대 시그니 1체를 대상으로 하고 그것을 바니시한다
local ON_PLAY_BANISH = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end end)
  c:RegisterEffect(e1)
end
]]

-- 【出】: 덱 위에서 3장을 트래시에 둔다
local MILL3 = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT) end)
  c:RegisterEffect(e1)
end
]]

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 Lv3 アト＝トレ
local function p03(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 96 do N[("%03d"):format(i)] = t:no(("WXDi-P03-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏羅：宇宙"}}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local zones = {"lrig_center", "lrig_assist_left", "lrig_assist_right"}
  local out = {}
  for i, no in ipairs(lrigs or {"WXDi-D01-004"}) do
    if no ~= "" then out[i] = t:put(t:no(no), 0, zones[i]) end
  end
  return table.unpack(out)
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

local function pick(t, hint, ...)
  t:expect(t:wait(hint), "힌트 " .. hint)
  t:expect(t:answer(...))
end

local function has(list, x)
  for _, v in ipairs(list) do if v == x then return true end end
  return false
end

-- ── 053 コードメイズ ヒメジジョ ──

case("P03-053: 상대 턴에 상대 시그니의 효과로 대상을 고를 때 가능하면 이 시그니를 대상으로 한다", "WXDi-P03-053 FAQ 1", function(t)
  p03(t)
  local h = t:put(N["053"], 0, "signi_center")
  local other = t:put(FILL, 0, "signi_left")
  t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
  t:script(111, ON_PLAY_BANISH)
  local s = t:put(111, 1, "hand")
  main(t, 1)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  t:expect(t:wait(HINT_TARGET) and has(t:request().options, other), "후보에는 있다")
  t:expect(not t:answer(other), "다른 시그니만 고르는 것은 안 된다")
  t:expect(t:answer(h))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(h, 0, "ena") and t:is_in(other, 0, "signi_left"))
end)

case("P03-053: 「１体まで」면 고르지 않아도 된다", "WXDi-P03-053 FAQ 1", function(t)
  p03(t)
  local h = t:put(N["053"], 0, "signi_center")
  t:put(FILL, 0, "signi_left")
  t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
  t:script(111, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,1,nil)
  end)
  c:RegisterEffect(e1)
end
]])
  local s = t:put(111, 1, "hand")
  main(t, 1)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  t:expect(t:wait(HINT_TARGET) and t:answer(), "0체")
  t:expect(t:wait(HINT_MAIN) and t:is_in(h, 0, "signi_center"))
end)

-- ── 072 THRILLING (추가 엑시드) ──

case("P03-072: 추가로 엑시드 4를 내면 3장 뽑고, 내지 않으면 2장 뽑고 1장 버린다", "WXDi-P03-072, WXDi-P03-005 FAQ 1", function(t)
  for _, ex in ipairs{true, false} do
    local center = p03(t)
    t:card{cid = 121, type = TYPE_LRIG, level = 0, color = COLOR_BLUE, lrig_types = {"アト"}}
    for _ = 1, 4 do t:put_under(t:put(121, 0, "lrig_deck"), center) end
    local sp = t:put(N["072"], 0, "hand")
    t:card{cid = 122, power = 1000, level = 1, color = COLOR_BLUE}
    t:put(122, 0, "ena")  -- 청색 1장(코스트 《青×1》)
    main(t)
    local hand = t:count(0, "hand")
    t:expect(t:answer(t:action(ACT_USE, sp)))
    for _ = 1, 10 do
      t:step()
      local r = t:request()
      if not r or r.hint == HINT_MAIN then break end
      if r.hint == HINT_SCRIPT then t:answer(ex and 1 or 0)
      elseif r.hint == HINT_SELECT or r.hint == HINT_DISCARD then t:answer(table.unpack(r.options, 1, math.max(r.min, 1)))
      else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    end
    t:expect(t:wait(HINT_MAIN))
    if ex then
      t:expect(t:count(0, "hand") == hand - 1 + 3 and #t:under(center) == 0 and t:count(0, "lrig_trash") == 4, "엑시드 4, 3장")
    else
      t:expect(t:count(0, "hand") == hand - 1 + 2 - 1 and #t:under(center) == 4, "2장 뽑고 1장 버림")
    end
  end
end)

-- ── 036 コードハート Ｐンライト ──

case("P03-036: 상대 루리그는 《無》《無》를 내야 어택할 수 있다", "WXDi-P03-036", function(t)
  for _, ena in ipairs{2, 1} do
    p03(t)
    t:put(N["036"], 0, "signi_center")
    local oc = t:center(1)
    t:fill(FILL, 1, "ena", ena)
    t:begin(1, PHASE_ATTACK)
    pick(t, HINT_TARGET, oc)
    local reached = false
    for _ = 1, 20 do
      t:step()
      local r = t:request()
      if not r then break end
      if r.hint == HINT_ATTACK_LRIG then
        reached = true
        t:answer(oc)
      elseif r.hint == HINT_ATTACK_SIGNI then t:answer()
      elseif r.hint == HINT_PAY_ENA then t:answer(table.unpack(r.options, 1, r.min))
      elseif r.hint == HINT_MAIN or r.hint == HINT_ENA_CHARGE then break
      else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    end
    if ena == 2 then
      t:expect(reached and t:count(1, "ena") == 0, "2장을 내고 어택")
    else
      t:expect(not reached and t:count(0, "life_cloth") == 5, "낼 수 없으면 어택할 수 없다")
    end
  end
end)

-- ── 065 蒼魔 ロノウェ ──

case("P03-065: 이 턴에 덱에서 3장 이상 트래시에 갔으면 턴 종료 시 1장 뽑는다(나중에 나와도 센다)", "WXDi-P03-065 FAQ 1", function(t)
  p03(t)
  t:card{cid = 113, power = 1000, level = 1, color = COLOR_BLUE}
  t:script(113, MILL3)
  local m = t:put(113, 0, "hand")
  local r = t:put(N["065"], 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, m, "signi_left")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, r, "signi_center")))
  t:expect(t:wait(HINT_MAIN))
  local hand = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_END)))
  t:expect(t:wait(HINT_ENA_CHARGE) and t:turn_player() == 1)
  t:expect(t:count(0, "hand") == hand + 1)
end)

-- ── 035 聖将姫 コウメイ ──

case("P03-035: 업 상태로 바니시되면 《白》《無》《無》로 다운 상태로 돌아오고, 다운 상태면 발동하지 않는다", "WXDi-P03-035 FAQ 2", function(t)
  for _, up in ipairs{true, false} do
    p03(t)
    local k = t:put(N["035"], 0, "signi_center")
    if not up then t:set_flags(k, 1) end
    t:fill(FILL, 0, "ena", 3)
    t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
    t:script(111, ON_PLAY_BANISH)
    local s = t:put(111, 1, "hand")
    main(t, 1)
    t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
    pick(t, HINT_TARGET, k)
    if up then
      pick(t, HINT_SCRIPT, 1)
      t:expect(t:wait(HINT_PAY_ENA) and t:answer(table.unpack(t:request().options, 1, 3)))
      if t:wait(HINT_ZONE) then t:expect(t:answer(t:request().options[1])) end
    end
    t:expect(t:wait(HINT_MAIN))
    if up then
      t:expect(not t:is_in(k, 0, "ena") and t:flags(k) & 1 == 1, "다운 상태로 장에")
    else
      t:expect(t:is_in(k, 0, "ena"), "다운 상태였으면 그대로")
    end
  end
end)

-- ── 056 羅石 ルベライト ──

case("P03-056: 상대 시그니의 효과 대상이 되면 처리 뒤에 그 시그니를 바니시한다", "WXDi-P03-056 FAQ 1", function(t)
  p03(t)
  local rb = t:put(N["056"], 0, "signi_center")
  t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
  t:script(111, ON_PLAY_BANISH)
  local s = t:put(111, 1, "hand")
  main(t, 1)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  pick(t, HINT_TARGET, rb)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(rb, 0, "ena") and t:is_in(s, 1, "ena"), "둘 다 에나로")
end)
