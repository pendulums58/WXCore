-- 존에 걸린 효과(wx_query_zone_effects, API 3.46): 「シグニゾーン１つを指定する」로 고른 존에 그 능력이 등록한 지속 효과. 근거: 사용자 요청 2026-12-19(지정한 존과 거기 걸린 효과를 화면에서 보기)

local SRC, OPP = 909981, 909982
local function setup(t)
  t:start{db = true, seed = 1}
  t:card{cid = OPP, power = 8000, level = 1, color = COLOR_WHITE}
  t:card{cid = SRC, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(SRC, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetOperation(function(e,tp)
    local z=Duel.SelectZone(tp,Duel.GetSigniZones(1-tp))
    if not z then return end
    local f=Effect.CreateEffect(e:GetHandler())
    f:SetType(EFFECT_TYPE_FIELD)
    f:SetCode(EFFECT_UPDATE_POWER)
    f:SetTargetRange(0,LOCATION_SIGNI)
    f:SetTarget(function(_,x) return x:GetZone()==z end)
    f:SetValue(-5000)
    f:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(f,tp)
    -- 카드 하나에 거는 효과는 존 효과가 아니다
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetCode(EFFECT_UPDATE_POWER)
    g:SetValue(1000)
    g:SetReset(RESET_PHASE+PHASE_END)
    e:GetHandler():RegisterEffect(g)
  end)
  c:RegisterEffect(e1)
end]])
  for p = 0, 1 do
    t:fill(OPP, p, "main_deck", 10)
    t:fill(OPP, p, "life_cloth", 5)
  end
  t:lrig(300101, 4, 11, {"タマ"}, COLOR_WHITE)
  t:put(300101, 0, "lrig_center")
  t:put(300101, 1, "lrig_center")
  local src = t:put(SRC, 0, "signi_left")
  local opp = t:put(OPP, 1, "signi_center")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  return src, opp
end

case("zone effects: 지정한 존에 그 능력이 건 효과만 보이고, 효과가 끝나면 사라진다", "wx_api.h wx_query_zone_effects(3.46)", function(t)
  local src, opp = setup(t)
  t:expect(#t:zone_effects(1, "signi_center") == 0, "처음엔 없다")
  t:expect(t:answer(t:action(ACT_ABILITY, src, 0)))
  t:expect(t:wait(HINT_ZONE), "존 고르기")
  local pick
  for _, o in ipairs(t:request().options) do if o == t:zone(1, "signi_center") then pick = o end end
  t:expect(pick and t:answer(pick), "상대 가운데 존")
  t:expect(t:wait(HINT_MAIN), "처리 뒤 메인")
  t:expect(t:power(opp) == 3000, "그 존의 시그니 파워 -5000: " .. t:power(opp))
  local fx = t:zone_effects(1, "signi_center")
  t:expect(#fx == 1 and fx[1].cid == SRC and fx[1].desc == SRC * 32 + 16, "효과 하나, 만든 능력과 카드")
  t:expect(#t:zone_effects(1, "signi_left") == 0 and #t:zone_effects(0, "signi_left") == 0, "다른 존·카드에 건 효과는 존 효과가 아니다")
  -- 턴을 넘긴다(상대 메인 페이즈까지)
  local mains = 0
  for _ = 1, 80 do
    t:step()
    local r = t:request()
    if not r then break end
    if r.hint == HINT_MAIN then mains = mains + 1 if mains == 2 then break end end
    local pass = (r.hint == HINT_MAIN or r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE) and t:action(ACT_END)
    if pass then t:answer(pass) else t:answer(table.unpack(r.options, 1, math.max(r.min, 1))) end
  end
  t:expect(mains == 2, "상대 메인 페이즈")
  t:expect(t:power(opp) == 8000 and #t:zone_effects(1, "signi_center") == 0, "턴이 끝나 효과가 끝나면 없다")
end)

case("zone effects: 清心の巫女 ユキ의 지정(능력을 잃는 존)", "WXEX2-04 【起】, 사용자 요청 2026-12-19", function(t)
  t:start{db = true, seed = 1}
  t:card{cid = OPP, power = 8000, level = 1, color = COLOR_WHITE}
  for p = 0, 1 do
    t:fill(OPP, p, "main_deck", 10)
    t:fill(OPP, p, "life_cloth", 5)
  end
  local y = t:put(6117, 0, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  t:put_under(t:put(OPP, 0, "trash"), y)  -- 엑시드 1(센터 아래 카드)
  t:put(OPP, 1, "signi_right")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, y, 0)), "【起】 엑시드 1(《白》 능력은 에나가 없어 못 쓴다)")
  t:step()
  local r = t:request()
  if r and r.hint ~= HINT_ZONE then t:answer(r.options[1]) end
  t:expect(t:wait(HINT_ZONE), "존 고르기")
  local pick
  for _, o in ipairs(t:request().options) do if o == t:zone(1, "signi_right") then pick = o end end
  t:expect(pick and t:answer(pick))
  t:expect(t:wait(HINT_MAIN))
  local fx = t:zone_effects(1, "signi_right")
  t:expect(#fx == 1 and fx[1].cid == 6117, "두 효과(능력 상실·새로 얻지 못함)를 한 줄로: " .. #fx)
end)

case("zone effects: 解明の巫女 ユキ처럼 존 둘을 고른 뒤 효과 하나면 두 존 모두에 보인다", "解明の巫女 ユキ(c4092) 【起】「シグニゾーンを２つまで指定し」, 사용자 요청 2026-12-19", function(t)
  t:start{db = true, seed = 1}
  t:card{cid = OPP, power = 8000, level = 1, color = COLOR_WHITE}
  t:card{cid = SRC, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(SRC, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetOperation(function(e,tp)
    local zs=Duel.GetSigniZones(1-tp)
    local z1=Duel.SelectZone(tp,zs)
    local rest={}
    for _,z in ipairs(zs) do if z~=z1 then rest[#rest+1]=z end end
    local z2=Duel.SelectZone(tp,rest)
    local f=Effect.CreateEffect(e:GetHandler())
    f:SetType(EFFECT_TYPE_FIELD)
    f:SetCode(EFFECT_LOSE_ABILITY)
    f:SetTargetRange(0,LOCATION_SIGNI)
    f:SetTarget(function(_,x) local z=x:GetZone() return z==z1 or z==z2 end)
    f:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(f,tp)
  end)
  c:RegisterEffect(e1)
end]])
  for p = 0, 1 do
    t:fill(OPP, p, "main_deck", 10)
    t:fill(OPP, p, "life_cloth", 5)
  end
  t:lrig(300101, 4, 11, {"タマ"}, COLOR_WHITE)
  t:put(300101, 0, "lrig_center")
  t:put(300101, 1, "lrig_center")
  local src = t:put(SRC, 0, "signi_left")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, src, 0)))
  t:expect(t:wait(HINT_ZONE) and t:answer(t:zone(1, "signi_left")))
  t:expect(t:wait(HINT_ZONE) and t:answer(t:zone(1, "signi_right")))
  t:expect(t:wait(HINT_MAIN))
  t:expect(#t:zone_effects(1, "signi_left") == 1 and #t:zone_effects(1, "signi_right") == 1, "고른 두 존")
  t:expect(#t:zone_effects(1, "signi_center") == 0, "안 고른 존은 없다")
end)
