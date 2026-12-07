-- WX25-CD1 구축덱 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local N = {}  -- 번호(2자리) → cid
local FILL, OPP3 = 100, 101

local function cd1(t)
  t:start{db = true, seed = 1}
  for i = 1, 22 do N[("%02d"):format(i)] = t:no(("WX25-CD1-%02d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_GREEN}
  t:signi(OPP3, 3000, COLOR_RED, 1)
  t:fill(FILL, 0, "main_deck", 15)
  t:fill(FILL, 1, "main_deck", 15)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다
local function drive(t, want, player)
  for _ = 1, 200 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
end

-- ── EFFECT_IGNITION_COST_DOWN 17 砂狼シロコ(水着) ──

case("CD1-17: 다음에 쓰는 루리그 【起】의 사용 코스트가 《無》 줄어든다", "WX25-CD1-17 카드 텍스트, FAQ 1", function(t)
  cd1(t)
  local l = t:put(N["04"], 0, "lrig_center")
  t:put(N["11"], 0, "signi_left")
  local s = t:put(N["17"], 0, "hand")
  t:put(FILL, 0, "ena")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:action(ACT_ABILITY, l, 0) == nil, "《緑》《無》은 에나 1장으로 낼 수 없다")
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_center")))
  t:expect(drive(t, HINT_MAIN, 0))
  local a = t:action(ACT_ABILITY, l, 0)
  t:expect(a ~= nil, "《緑》만 내면 된다")
  t:expect(a and t:answer(a))
  t:expect(drive(t, HINT_MAIN, 0))
  t:expect(t:count(0, "ena") == 0, "에나 1장을 냈다")
end)

-- ── Duel.GetEnaPlacedThisTurn(p, true) 13 千鳥ミチル ──

case("CD1-13: 코스트·효과로 에나에 놓였을 때만. 에나 페이즈의 에나 차지는 아니다", "WX25-CD1-13 카드 텍스트, FAQ 1", function(t)
  for _, by_effect in ipairs{false, true} do
    cd1(t)
    t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
    t:put(N["13"], 0, "signi_left")
    t:put(N["11"], 0, "ena")
    t:put(FILL, 0, "hand")
    local o = t:put(OPP3, 1, "signi_center")
    if by_effect then
      t:card{cid = 909951, power = 1000, level = 1, color = COLOR_GREEN}
      t:script(909951, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e1)
end]])
      local h = t:put(909951, 0, "signi_right")
      t:begin(0, PHASE_MAIN)
      t:expect(t:wait(HINT_MAIN))
      t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
    else
      t:begin(0, PHASE_ENA)
    end
    t:expect(drive(t, HINT_ATTACK_SIGNI, 0))
    t:expect(t:is_in(o, 1, by_effect and "ena" or "signi_center"), by_effect and "효과로 에나에 놓였다: 바니시" or "에나 페이즈의 차지만: 발동하지 않는다")
  end
end)
