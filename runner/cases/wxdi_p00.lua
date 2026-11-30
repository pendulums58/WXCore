-- WXDi-P00 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- 대상을 하나 고르고 트래시에 두는 효과: 스펠·【出】 시그니
local TO_TRASH = [[
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.SendToTrash(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e1)
end
]]
local SPELL = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
]] .. TO_TRASH
local ON_PLAY = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
]] .. TO_TRASH

local function p00(t)
  t:start{db = true, seed = 1}
  for i = 1, 88 do N[("%03d"):format(i)] = t:no(("WXDi-P00-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE, classes = {"奏羅：宇宙"}}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:card{cid = 102, type = TYPE_SPELL, color = COLOR_RED}
  t:script(102, SPELL)
  t:card{cid = 103, power = 1000, level = 1, color = COLOR_RED}
  t:script(103, ON_PLAY)
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- ── 064 カンネイ ──

case("P00-064: 패 4장 이상이면 +3000, 【シャドウ（スペル）】는 스펠의 대상만 막는다", "WXDi-P00-064, 용어집: シャドウ", function(t)
  p00(t)
  local k = t:put(N["064"], 0, "signi_center")
  local other = t:put(FILL, 0, "signi_left")
  t:fill(FILL, 0, "hand", 4)
  local sp = t:put(102, 1, "hand")
  local sg = t:put(103, 1, "hand")
  t:expect(t:power(k) == 13000)
  main(t, 1)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(t:wait(HINT_TARGET))
  local o = t:request().options
  t:expect(#o == 1 and o[1] == other, "스펠은 カンネイ를 대상으로 할 수 없다")
  t:expect(t:answer(other))
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_PLAY, sg, "signi_left")))
  t:expect(t:wait(HINT_TARGET))
  o = t:request().options
  t:expect(#o == 1 and o[1] == k, "시그니의 【出】은 대상으로 할 수 있다")
end)

case("P00-064: 패가 3장이면 +3000도 【シャドウ（スペル）】도 없다", "WXDi-P00-064", function(t)
  p00(t)
  local k = t:put(N["064"], 0, "signi_center")
  t:fill(FILL, 0, "hand", 3)
  local sp = t:put(102, 1, "hand")
  t:expect(t:power(k) == 10000)
  main(t, 1)
  t:expect(t:answer(t:action(ACT_USE, sp)))
  t:expect(t:wait(HINT_TARGET))
  t:expect(t:request().options[1] == k)
end)
