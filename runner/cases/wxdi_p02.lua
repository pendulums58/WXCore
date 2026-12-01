-- WXDi-P02 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 용어집

local N = {}  -- 번호(3자리) → cid
local FILL, OPP = 100, 101

-- 대상을 하나 고르고 트래시에 두는 【出】 시그니
local ON_PLAY = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp) local tc=Duel.GetFirstTarget() if tc then Duel.SendToTrash(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e1)
end
]]

-- 【出】: 패의 시그니 1장을 「【出】能力は発動しない」로 장에 낸다
local PUT_NO_PLAY = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_HAND,0,nil),1,1):GetFirst()
    if x then Duel.PutOnField(x,tp,true) end
  end)
  c:RegisterEffect(e1)
end
]]

-- 【出】: 상대 에나 2장을 트래시에 둔다
local TRASH_ENA2 = [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
end
]]

-- lrigs: 내 루리그 카드 번호(센터, 왼쪽·오른쪽 어시스트). 상대 센터는 Lv3 アト＝トレ
local function p02(t, lrigs)
  t:start{db = true, seed = 1}
  for i = 1, 96 do N[("%03d"):format(i)] = t:no(("WXDi-P02-%03d"):format(i)) end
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

local function down(t, c) return t:flags(c) & 1 == 1 end

-- ── 【ハーモニー】 (035 大装 ヤエキリ) ──

case("P02-035: 【ハーモニー】 업 상태 적색 루리그를 다운하면 시그니는 업, 다운하지 않기로 하면 시그니를 다운", "WXDi-P02-035 FAQ 1, 용어집: ハーモニー", function(t)
  for _, yes in ipairs{true, false} do
    local _, red = p02(t, {"WXDi-D01-004", "WXDi-P02-010"})
    local y = t:put(N["035"], 0, "hand")
    main(t)
    t:expect(t:answer(t:action(ACT_PLAY, y, "signi_center")))
    pick(t, HINT_SCRIPT, yes and 1 or 0)
    if yes then pick(t, HINT_SELECT, red) end
    t:expect(t:wait(HINT_MAIN))
    t:expect(down(t, red) == yes and down(t, y) == not yes, yes and "루리그 다운" or "시그니 다운")
  end
end)

case("P02-035: 【ハーモニー】 조건에 맞는 루리그가 없으면 묻지 않고 시그니를 다운", "WXDi-P02-035 FAQ 1", function(t)
  local center = p02(t)  -- 녹색 アト＝トレ뿐
  local y = t:put(N["035"], 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, y, "signi_center")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(down(t, y) and not down(t, center))
end)

case("P02-035: 【ハーモニー】는 【出】이 아니라 「【出】能力は発動しない」로 나와도 발동", "용어집: ハーモニー", function(t)
  p02(t)
  t:card{cid = 112, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(112, PUT_NO_PLAY)
  local s = t:put(112, 0, "hand")
  local y = t:put(N["035"], 0, "hand")
  main(t)
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  pick(t, HINT_SELECT, y)
  if t:wait(HINT_ZONE) then t:expect(t:answer(t:request().options[1])) end
  t:expect(t:wait(HINT_MAIN))
  t:expect(not t:is_in(y, 0, "hand") and down(t, y), "적색 루리그가 없어 다운")
end)

-- ── 030 VOGUE3 マドカ ──

case("P02-030: 레벨 1 루리그를 루리그 덱에 돌려보내고 아래 카드는 그 존의 루리그로 남는다", "WXDi-P02-030 (下のカードは場に残す)", function(t)
  local madoka, dol = p02(t, {"WXDi-P02-030", "WXDi-P02-031"})
  t:card{cid = 121, type = TYPE_ASSIST_LRIG, level = 0, color = COLOR_BLACK, lrig_types = {"ムジカ"}, teams = {"DIAGRAM"}}
  local zero = t:put(121, 0, "lrig_deck")
  t:put_under(zero, dol)
  main(t)
  t:expect(t:answer(t:action(ACT_ABILITY, madoka)))
  pick(t, HINT_TARGET, dol)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(dol, 0, "lrig_deck"), "레벨 1은 루리그 덱으로")
  t:expect(t:is_in(zero, 0, "lrig_assist_left"), "레벨 0이 어시스트 존에 남는다")
  t:expect(t:action(ACT_ABILITY, madoka) == nil, "《ゲーム１回》")
end)

-- ── 038 羅星姫 ホウオーザ ──

case("P02-038: 이 턴에 내 효과로 상대 에나가 2장 이상 트래시에 갔으면 턴 종료 시 1장 뽑는다", "WXDi-P02-038", function(t)
  for _, n in ipairs{2, 0} do
    p02(t, {"WXDi-D01-004", "WXDi-P02-017"})  -- 백색 LION
    local h = t:put(N["038"], 0, "signi_center")
    t:fill(FILL, 1, "ena", 2)
    t:card{cid = 113, power = 1000, level = 1, color = COLOR_WHITE}
    t:script(113, TRASH_ENA2)
    local s = t:put(113, 0, "hand")
    main(t)
    if n == 2 then
      t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
      t:expect(t:wait(HINT_SELECT) and t:answer(table.unpack(t:cards(1, "ena"))))
      t:expect(t:wait(HINT_MAIN))
    end
    local hand = t:count(0, "hand")
    t:expect(t:answer(t:action(ACT_END)))
    t:expect(t:wait(HINT_ENA_CHARGE) and t:turn_player() == 1)
    t:expect(t:count(0, "hand") == hand + (n == 2 and 1 or 0), "에나 " .. n .. "장")
    t:expect(down(t, h) == false)
  end
end)

-- ── 043 ドライ＝インフルＤ型 ──

case("P02-043: 상대 효과의 대상이 되면 그 효과가 끝난 뒤 1장 뽑고 【エナチャージ１】", "WXDi-P02-043 FAQ 3", function(t)
  p02(t)
  local d = t:put(N["043"], 0, "signi_center")
  t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
  t:script(111, ON_PLAY)
  local s = t:put(111, 1, "hand")
  main(t, 1)
  local hand, ena = t:count(0, "hand"), t:count(0, "ena")
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  pick(t, HINT_TARGET, d)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(d, 0, "trash"), "트래시에 놓인 뒤에도")
  t:expect(t:count(0, "hand") == hand + 1 and t:count(0, "ena") == ena + 1)
end)

case("P02-043: 내 효과의 대상이 된 것으로는 발동하지 않는다", "WXDi-P02-043 FAQ 3", function(t)
  p02(t)
  local d = t:put(N["043"], 0, "signi_center")
  t:card{cid = 111, power = 1000, level = 1, color = COLOR_RED}
  t:script(111, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  c:RegisterEffect(e1)
end
]])
  local s = t:put(111, 0, "hand")
  main(t)
  local hand = t:count(0, "hand")
  t:expect(t:answer(t:action(ACT_PLAY, s, "signi_left")))
  pick(t, HINT_TARGET, d)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:count(0, "hand") == hand - 1, "낸 1장만 줄었다")
end)

-- ── 052 コードメイズ シンフォーズ ──

case("P02-052: 정면이 빈 어택 시그니 앞으로 옮기면 그 시그니와 배틀한다", "WXDi-P02-052 FAQ 1", function(t)
  p02(t)
  local sy = t:put(N["052"], 0, "signi_left")  -- 8000
  local atk = t:put(OPP, 1, "signi_left")       -- 정면(내 signi_right)이 비어 있다
  t:single(atk, EFFECT_UPDATE_POWER, 7000, 1)   -- 10000
  t:begin(1, PHASE_ATTACK)
  pick(t, HINT_ATTACK_SIGNI, atk)
  pick(t, HINT_SCRIPT, 1)
  t:expect(t:wait(HINT_ATTACK_SIGNI) or t:wait(HINT_ATTACK_LRIG))
  t:expect(t:is_in(sy, 0, "ena"), "어택한 시그니의 정면으로 가 배틀로 바니시")
  t:expect(t:count(0, "life_cloth") == 5, "대미지 없음")
end)

-- ── 053 コードメイズ デカサンバシ ──

case("P02-053: 정면의 시그니가 어택했을 때 다른 존으로 옮기면 대미지를 받는다", "WXDi-P02-053 FAQ 1", function(t)
  p02(t)
  local dk = t:put(N["053"], 0, "signi_center")
  local atk = t:put(OPP, 1, "signi_center")
  t:begin(1, PHASE_ATTACK)
  pick(t, HINT_ATTACK_SIGNI, atk)
  pick(t, HINT_SCRIPT, 1)
  t:expect(t:wait(HINT_ZONE) and #t:request().options == 2 and t:answer(t:request().options[1]))
  t:expect(t:wait(HINT_ATTACK_SIGNI) or t:wait(HINT_ATTACK_LRIG))
  t:expect(not t:is_in(dk, 0, "signi_center") and t:count(0, "life_cloth") == 4)
end)
