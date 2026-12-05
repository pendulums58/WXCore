-- WXDi-P10 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP, PAYER = 100, 101, 120

local function p10(t)
  t:start{db = true, seed = 1}
  for i = 1, 78 do N[("%03d"):format(i)] = t:no(("WXDi-P10-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  -- 「【起】《無》《無》(어택 페이즈)：PAID += 1」 시그니
  t:card{cid = PAYER, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(PAYER, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTiming(TIMING_ATTACK)
  e1:SetEnaCost("{C}{C}")
  e1:SetOperation(function() PAID=(PAID or 0)+1 end)
  c:RegisterEffect(e1)
end]])
end

-- ── 041 羅植姫　タナバタ ──

case("P10-041: 어택 페이즈에 아래 카드를 에나처럼 내고, 한 턴 3장까지", "WXDi-P10-041 FAQ 1·2", function(t)
  p10(t)
  local h = t:put(N["041"], 0, "signi_center")
  for _ = 1, 4 do t:put_under(t:put(FILL, 0, "trash"), h) end
  local e = t:put(FILL, 0, "ena")
  local p = t:put(PAYER, 0, "signi_left")
  t:begin(0, PHASE_ATTACK)
  t:expect(t:wait(HINT_PRE_ATTACK), "어택 페이즈")
  local under = t:under(h)
  t:expect(#under == 6, "개시 시 2장 더 " .. #under)
  -- 1번째: 아래 카드 2장
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_PAY_ENA) and t:answer(under[1], under[2]))
  t:expect(t:wait(HINT_PRE_ATTACK) and t:global("PAID") == 1 and #t:under(h) == 4, "아래 2장으로 " .. #t:under(h))
  -- 2번째: 아래 카드 2장은 거부(이번 턴 3장째를 넘는다), 아래 1장 + 에나 1장은 된다
  under = t:under(h)
  t:expect(t:answer(t:action(ACT_ABILITY, p, 0)) and t:wait(HINT_PAY_ENA))
  t:expect(not t:answer(under[1], under[2]), "4장째는 거부")
  t:expect(t:answer(under[1], e))
  t:expect(t:wait(HINT_PRE_ATTACK) and t:global("PAID") == 2 and #t:under(h) == 3 and t:count(0, "ena") == 0, "아래 1장 + 에나 1장")
end)

-- ── 007 ミルルン・セツナ ──

case("P10-007: 상대 스펠의 사용 코스트가 《無×1》 늘어난다", "WXDi-P10-007", function(t)
  for _, n in ipairs{1, 2} do
    p10(t)
    t:put(N["007"], 0, "lrig_center")
    t:card{cid = 130, type = TYPE_SPELL, color = COLOR_WHITE, cost = "{C}", timing = TIMING_MAIN}
    local sp = t:put(130, 1, "hand")
    t:fill(FILL, 1, "ena", n)
    t:begin(1, PHASE_MAIN)
    t:expect(t:wait(HINT_MAIN))
    t:expect((t:action(ACT_USE, sp) ~= nil) == (n == 2), "에나 " .. n .. "장")
  end
end)
