-- WX25-P1 부스터 카드 스크립트 케이스. 근거는 카드별 FAQ(cards.json)와 카드 텍스트

local N = {}  -- 번호(3자리) → cid
local FILL, OPP3, OPP8 = 100, 101, 102

local function p1(t)
  t:start{db = true, seed = 1}
  for i = 1, 118 do N[("%03d"):format(i)] = t:no(("WX25-P1-%03d"):format(i)) end
  t:card{cid = FILL, power = 1000, level = 1, color = COLOR_WHITE}
  t:signi(OPP3, 3000, COLOR_RED, 1)
  t:signi(OPP8, 8000, COLOR_RED, 2)
  t:fill(FILL, 0, "main_deck", 15)
  t:fill(FILL, 1, "main_deck", 15)
  t:fill(FILL, 0, "life_cloth", 5)
  t:fill(FILL, 1, "life_cloth", 5)
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 0, "lrig_center")
end

-- want 힌트까지 다른 요청은 첫 후보·yes로 답한다. attacker 플레이어는 시그니 어택만 첫 후보로 한다(루리그는 어택하지 않는다)
local function drive(t, want, player, attacker)
  for _ = 1, 160 do
    t:step()
    local r = t:request()
    if not r then return nil end
    if r.hint == want and (player == nil or r.player == player) then return r end
    if r.hint == HINT_ATTACK_SIGNI and r.player == attacker and #r.options > 0 then t:answer(r.options[1]) goto next end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass)
    elseif r.hint == HINT_ATTACK_SIGNI or r.hint == HINT_ATTACK_LRIG then t:answer()
    elseif r.hint == HINT_SCRIPT or r.hint == HINT_USE_TRIGGER or r.hint == HINT_LIFEBURST then t:answer(1)
    else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
    ::next::
  end
end

-- ── 조건 붙은 【アサシン】 (062·100 등) ──

local function assassin(t)
  -- 【アサシン（パワー5000以下のシグニ）】를 가진 파워 10000 시그니
  t:card{cid = 909901, power = 10000, level = 1, color = COLOR_BLACK}
  t:script(909901, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_ASSASSIN)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,x) return x and x:IsSigni() and x:GetPower()<=5000 end)
  c:RegisterEffect(e1)
end]])
  return t:put(909901, 0, "signi_center")
end

case("P1-100: 【アサシン（パワー5000以下）】는 정면이 그 조건이면 배틀하지 않고 데미지", "WX25-P1-100", function(t)
  p1(t)
  assassin(t)
  local d = t:put(OPP3, 1, "signi_center")
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(t:is_in(d, 1, "signi_center"), "정면 시그니와 배틀하지 않았다")
  t:expect(t:count(1, "life_cloth") == 4, "데미지: " .. t:count(1, "life_cloth"))
end)

case("P1-100: 정면이 조건 밖이면 보통 배틀", "WX25-P1-100", function(t)
  p1(t)
  assassin(t)
  local d = t:put(OPP8, 1, "signi_center")
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_MAIN, 1, 0)
  t:expect(not t:is_in(d, 1, "signi_center"), "배틀로 바니시")
  t:expect(t:count(1, "life_cloth") == 5, "데미지 없음: " .. t:count(1, "life_cloth"))
end)

-- ── EFFECT_NO_BLOCK TK6 幻怪　ヤミノザンシ ──

case("P1-TK6: 정면에서 어택한 상대 시그니와 배틀하지 않아 데미지를 받는다", "WX25-P1-TK6 FAQ 2", function(t)
  p1(t)
  t:put(OPP8, 0, "signi_center")
  local z = t:put(t:no("WX25-P1-TK6"), 1, "signi_center")
  t:begin(0, PHASE_ATTACK)
  drive(t, HINT_ATTACK_LRIG, 0, 0)  -- 상대 메인 페이즈 개시 시에는 스스로 제외되니 그 전에 본다(FAQ 3)
  t:expect(t:is_in(z, 1, "signi_center"), "배틀하지 않아 남는다")
  t:expect(t:count(1, "life_cloth") == 4, "데미지: " .. t:count(1, "life_cloth"))
end)

-- ── EFFECT_ASSIST_ATTACK 048 Calm before the gong ──

case("P1-048: 레벨 1 이상 어시스트 루리그도 루리그 어택 후보", "WX25-P1-048 FAQ 1", function(t)
  p1(t)
  t:card{cid = 909902, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909902, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_ASSIST_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  c:RegisterEffect(e1)
end]])
  t:put(909902, 0, "signi_left")
  local a = t:put(N["049"], 0, "lrig_assist_left")  -- リル・炎盾(레벨 2)
  t:begin(0, PHASE_ATTACK)
  local r = drive(t, HINT_ATTACK_LRIG, 0)
  local found = false
  for _, o in ipairs(r and r.options or {}) do if o == a then found = true end end
  t:expect(r and #r.options == 2 and found, "센터와 어시스트")
  t:expect(t:answer(a))
  drive(t, HINT_ATTACK_LRIG, 0)
  t:expect(t:count(1, "life_cloth") == 4, "어시스트 어택 데미지: " .. t:count(1, "life_cloth"))
end)

-- ── EFFECT_USE_FROM_TRASH 022 ミルルン・ケミストリー ハプニング ──

case("P1-022: 트래시의 스펠을 이 턴 사용할 수 있다", "WX25-P1-022 FAQ 1", function(t)
  p1(t)
  local m = t:put(N["022"], 0, "lrig_center")
  local spell = t:put(t:no("WX25-P1-097"), 0, "trash")  -- 楽団(《緑》×0)
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:action(ACT_USE, spell) == nil, "전에는 못 쓴다")
  -- 첫 【起】는 코스트(레벨 2 이하 ＜原子＞)가 없어 쓸 수 없으니 후보는 ハプニング 하나
  t:expect(t:answer(t:action(ACT_ABILITY, m, 0)), "ハプニング")
  local r = drive(t, HINT_MAIN, 0)
  t:expect(r and t:action(ACT_USE, spell) ~= nil, "트래시에서 쓸 수 있다")
end)

-- ── EFFECT_LEAVE_GUARD label 1 056 羅原闘姫　Ｎｅ ──

case("P1-056: 상대 효과로 패에 돌아가는 ＜原子＞를 대신 바니시할 수 있다", "WX25-P1-056 FAQ 1", function(t)
  p1(t)
  t:put(N["056"], 0, "signi_left")
  local x = t:put(N["080"], 0, "signi_center")  -- 羅原　Pm
  t:card{cid = 909903, power = 1000, level = 1, color = COLOR_WHITE}
  t:script(909903, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetLevel()==1 end,tp,0,LOCATION_SIGNI,nil):GetFirst()
    if x then Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e1)
end]])
  local h = t:put(909903, 1, "signi_left")
  t:begin(1, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, h, 0)))
  t:step()
  local r = t:request()
  t:expect(r and r.player == 0, "대신 바니시할지 묻는다")
  t:answer(1)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:is_in(x, 0, "ena"), "패가 아니라 바니시로 에나에")
end)
