-- WXDi-P07 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 WXDi-D01-004
local function p07(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 99 do N[("%03d"):format(i)] = t:no(("WXDi-P07-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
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

-- 다음 메인까지 요청에 답한다(고르기는 첫 후보, 예/아니오는 yes)
local function drive(t)
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN then return r end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

local THREE = {"WXDi-D01-004", "WXDi-D01-006", "WXDi-D01-008"}

-- ── 006 発進！WIXOSSロボ ──

case("P07-006: 이 게임에 코인을 얻은 적이 없으면 코인 5장", "WXDi-P07-006", function(t)
  p07(t, THREE)
  local pc = t:put(N["006"], 0, "lrig_deck")
  main(t)
  t:expect(t:answer(t:action(ACT_USE, pc)) and drive(t))
  t:expect(t:coins(0) == 5, "코인 " .. t:coins(0))
end)

case("P07-006: 코인을 얻은 적이 있으면 얻지 않고, 그 뒤로는 코인을 얻을 수 없다", "WXDi-P07-006", function(t)
  p07(t, THREE)
  local pc = t:put(N["006"], 0, "lrig_deck")
  t:add_coin(0, 1)
  main(t)
  t:expect(t:coins(0) == 1)
  t:expect(t:answer(t:action(ACT_USE, pc)) and drive(t))
  t:expect(t:coins(0) == 1, "얻지 않는다 " .. t:coins(0))
  t:add_coin(0, 2)
  t:step()
  t:expect(t:coins(0) == 1, "얻을 수 없다 " .. t:coins(0))
end)

-- ── Duel.PayCoin(「《コインアイコン》を支払ってもよい」) ──

case("Duel.PayCoin: 코인이 모자라면 내지 않고 false", "WXDi-P07-055", function(t)
  for _, have in ipairs{1, 2} do
    p07(t)
    t:card{cid = 110, power = 1000, level = 1, color = COLOR_WHITE}
    t:script(110, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) PAID=Duel.PayCoin(tp,2) end)
  c:RegisterEffect(e1)
end]])
    local x = t:put(110, 0, "signi_left")
    t:add_coin(0, have)
    main(t)
    t:expect(t:answer(t:action(ACT_ABILITY, x, 0)) and drive(t))
    t:expect(t:global("PAID") == (have == 2) and t:coins(0) == (have == 2 and 0 or 1), have .. "장 → " .. t:coins(0))
  end
end)

-- ── 036 ナナシ・浄化 ──

case("P07-036: 감염 상태면 「バニッシュされない」여도 트래시에", "WXDi-P07-036 FAQ 1", function(t)
  p07(t, {"WXDi-D01-004", "WXDi-P07-034"})
  local g = t:put(N["036"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  local o = t:put(OPP, 1, "signi_left")
  t:single(o, EFFECT_NO_MOVE, NOMOVE_BANISH, 1)
  t:place_virus(1, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")) and drive(t))
  t:expect(t:is_in(o, 1, "trash"), "트래시에 " .. tostring(t:at(o)))
end)

case("P07-036: 감염 상태가 아니면 바니시(「バニッシュされない」면 남는다)", "WXDi-P07-036 FAQ 1", function(t)
  p07(t, {"WXDi-D01-004", "WXDi-P07-034"})
  local g = t:put(N["036"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  local o = t:put(OPP, 1, "signi_left")
  t:single(o, EFFECT_NO_MOVE, NOMOVE_BANISH, 1)
  main(t)
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")) and drive(t))
  t:expect(t:is_in(o, 1, "signi_left"), "남는다 " .. tostring(t:at(o)))
end)

-- ── 039 聖将姫　ゆきめ//メモリア ──

case("P07-039: 어택 페이즈에 정면의 시그니가 배틀로 바니시되면 트래시에", "WXDi-P07-039 【常】", function(t)
  p07(t)
  local y = t:put(N["039"], 0, "signi_left")
  local o = t:put(OPP, 1, "signi_right")  -- 왼쪽의 정면은 상대의 오른쪽
  t:begin(0, PHASE_ATTACK)
  for _ = 1, 40 do
    t:step()
    local r = t:request()
    if not r then break end
    if r.hint == HINT_ATTACK_SIGNI then
      if t:flags(y) & 1 ~= 0 then break end
      t:answer(y)
    elseif r.hint == HINT_ANNOUNCE then t:answer(r.options[1])
    else
      local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
      if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    end
  end
  t:expect(t:is_in(o, 1, "trash"), "트래시에 " .. tostring(t:at(o)))
end)

-- ── 041 羅星姫　カーニバル//メモリア ──

case("P07-041: 【起】으로 자기 자신과 같은 카드가 되어도 《ターン１回》는 이어진다(같은 턴에 다시 못 쓴다)", "용어집: ターン１回, 사용자 결정 2026-12-07", function(t)
  p07(t)
  local x = t:put(N["041"], 0, "signi_left")
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, x, 0)) and drive(t))
  t:expect(t:action(ACT_ABILITY, x, 0) == nil, "다시 쓸 수 있음")
end)
