-- WXDi-P12 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP, LB, SPELL, BLUE = 100, 101, 102, 103, 104  -- SPELL: 스크립트 없는 스펠(《ディソナアイコン》 아님)

-- 라이프 버스트: LBX += 1
local LB_SCRIPT = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function() LBX=(LBX or 0)+1 end)
  c:RegisterEffect(e1)
end]]

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 WXDi-D01-004
local function p12(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 89 do N[("%03d"):format(i)] = t:no(("WXDi-P12-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP, 3000, COLOR_RED, 1)
  t:card{cid = LB, power = 1000, level = 1, color = COLOR_WHITE, burst = 1}
  t:script(LB, LB_SCRIPT)
  t:card{cid = SPELL, type = TYPE_SPELL, color = COLOR_WHITE, cost = "{C}", timing = TIMING_MAIN}
  t:card{cid = BLUE, power = 1000, level = 1, color = COLOR_BLUE}
  t:fill(FILL, 0, "main_deck", 10)
  t:fill(FILL, 1, "main_deck", 10)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local zones = {"lrig_center", "lrig_assist_left", "lrig_assist_right"}
  local out = {}
  for i, no in ipairs(lrigs or {"WXDi-D01-004"}) do out[i] = t:put(t:no(no), 0, zones[i]) end
  return table.unpack(out)
end

local function main(t, p)
  t:begin(p or 0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
end

-- 다음 메인까지 요청에 답한다(고르기는 첫 후보, 예/아니오·라이프 버스트·코스트 지불 확인은 yes)
local function drive(t, stop)
  for _ = 1, 60 do
    t:step()
    local r = t:request()
    if not r or r.hint == HINT_MAIN or r.hint == stop then return r end
    if r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

local THREE = {"WXDi-P12-006", "WXDi-P12-027", "WXDi-P12-033"}  -- 백 ユキ·적 レイラ·청 エルドラ(【ドリームチーム】 3색)

-- ── 001 黒点の記憶 ──

case("P12-001: 【シグニバリア】는 시그니의 어택 데미지를 한 번 막고 소비된다", "WXDi-P12-001 FAQ 1·2·3", function(t)
  p12(t, THREE)
  local pc = t:put(N["001"], 0, "lrig_deck")
  t:fill(FILL, 0, "ena", 2)
  local a, b = t:put(OPP, 1, "signi_left"), t:put(OPP, 1, "signi_right")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, pc)) and drive(t))
  t:expect(t:answer(t:action(ACT_END)) and t:wait(HINT_MAIN), "상대 메인")
  t:expect(t:answer(t:action(ACT_END)) and t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:answer(a) and t:wait(HINT_ATTACK_SIGNI))
  t:expect(t:count(0, "life_cloth") == 5, "첫 데미지는 막는다 " .. t:count(0, "life_cloth"))
  t:expect(t:answer(b) and t:wait(HINT_MAIN))
  t:expect(t:count(0, "life_cloth") == 4, "두 번째는 크러시 " .. t:count(0, "life_cloth"))
end)

-- ── 035 エルドラ！バースト・ラッシュ！ ──

case("P12-035: 코스트로 크러시한 카드의 라이프 버스트가 두 번 발동한다", "WXDi-P12-035 FAQ 3", function(t)
  p12(t, {"WXDi-P12-006", "WXDi-P12-033"})
  local g = t:put(N["035"], 0, "lrig_deck")
  t:put(LB, 0, "life_cloth")
  main(t, 0)
  t:expect(t:answer(t:action(ACT_GROW, g, "lrig_assist_left")))
  local r = drive(t, HINT_TRIGGER_ORDER)
  if r and r.hint == HINT_TRIGGER_ORDER then
    t:expect(t:answer(r.options[1]))  -- 위 【出】부터
    drive(t)
  end
  t:expect(t:global("LBX") == 2, "두 번 " .. tostring(t:global("LBX")))
end)

-- ── 047 羅輝石　シークラ//ディソナ ──

case("P12-047: 상대가 《無》를 내지 않으면 크러시한 카드의 라이프 버스트는 발동하지 않는다", "WXDi-P12-047, WXDi-P12-007", function(t)
  for _, ena in ipairs{0, 1} do
    p12(t, {"WXDi-P12-007"})
    local s = t:put(N["047"], 0, "signi_center")
    t:put(LB, 1, "life_cloth")
    t:fill(FILL, 1, "ena", ena)
    t:begin(0, PHASE_ATTACK)
    t:expect(t:wait(HINT_ATTACK_SIGNI) and t:answer(s))
    drive(t, HINT_ATTACK_SIGNI)
    t:expect((t:global("LBX") == 1) == (ena == 1), "에나 " .. ena .. ": " .. tostring(t:global("LBX")))
  end
end)

-- ── 073 蒼将　ソウイ//ディソナ ──

case("P12-073: 배틀로 바니시한 상대의 동결 시그니는 트래시로", "WXDi-P12-073", function(t)
  for _, frozen in ipairs{true, false} do
    p12(t)
    local s = t:put(N["073"], 0, "signi_center")
    local o = t:put(OPP, 1, "signi_center")
    if frozen then t:set_flags(o, CF_DOWN | CF_FROZEN) end
    t:begin(0, PHASE_ATTACK)
    t:expect(t:wait(HINT_ATTACK_SIGNI) and t:answer(s))
    drive(t, HINT_ATTACK_SIGNI)
    t:expect(t:is_in(o, 1, frozen and "trash" or "ena"), "동결 " .. tostring(frozen) .. " " .. tostring(t:at(o)))
  end
end)

-- ── 075 EXTRA ──

case("P12-075: 《ディソナアイコン》가 아닌 스펠을 쓴 턴에는 못 쓰고, 쓴 뒤에는 그런 스펠을 못 쓴다", "WXDi-P12-075", function(t)
  p12(t)
  local ex = t:put(N["075"], 0, "hand")
  local sp = t:put(SPELL, 0, "hand")
  local np = t:put(N["062"], 0, "hand")
  t:fill(BLUE, 0, "ena", 1)
  t:fill(FILL, 0, "ena", 2)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, ex)) and drive(t))
  t:expect(t:action(ACT_USE, sp) == nil, "ディソナ가 아닌 스펠은 못 쓴다")
  t:expect(t:action(ACT_USE, np) ~= nil, "ディソナ 스펠은 쓴다")
  p12(t)
  ex = t:put(N["075"], 0, "hand")
  sp = t:put(SPELL, 0, "hand")
  t:fill(BLUE, 0, "ena", 3)
  main(t, 0)
  t:expect(t:answer(t:action(ACT_USE, sp)) and drive(t))
  t:expect(t:action(ACT_USE, ex) == nil, "먼저 쓴 스펠이 있으면 못 쓴다")
end)
