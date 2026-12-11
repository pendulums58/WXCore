-- 카드 정보 창의 지금 상태(wx_query_card_state, API 3.36): 지금 클래스·능력 상실. 근거: 사용자 요청(유프로식 현재 상태 표시)

case("card state: 얻은 클래스는 지금 클래스에 들고, 능력을 잃으면 flags 2(모두)", "wx_api.h wx_card_state", function(t)
  t:start{db = true, seed = 1}
  t:card{cid = 100, power = 1000, level = 1, color = COLOR_WHITE}
  t:fill(100, 0, "main_deck", 10)
  t:fill(100, 1, "main_deck", 10)
  t:lrig(300101, 4, 11, {"タマ"}, COLOR_WHITE)  -- 리미트가 모자라 룰 처리로 시그니가 트래시되지 않게
  t:put(300101, 0, "lrig_center")
  t:put(t:no("WXDi-D01-004"), 1, "lrig_center")
  local arc = t:put(t:no("WD13-013"), 0, "signi_left")  -- 先駆の大天使　アークゲイン: ＜天使＞, 능력 셋
  t:card{cid = 909971, power = 1000, level = 1, color = COLOR_BLACK}
  t:script(909971, [[
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetRange(LOCATION_SZONE)
  e1:SetOperation(function(e,tp)
    local x=Duel.GetMatchingGroup(function(y) return y:GetCode()==]] .. t:no("WD13-013") .. [[ end,tp,LOCATION_SIGNI,0,nil):GetFirst()
    local a=Effect.CreateEffect(e:GetHandler())
    a:SetType(EFFECT_TYPE_SINGLE)
    a:SetCode(EFFECT_ADD_CLASS)
    a:SetValue(aux.Class(0,RACE_AKUMA))
    x:RegisterEffect(a)
    local l=Effect.CreateEffect(e:GetHandler())
    l:SetType(EFFECT_TYPE_SINGLE)
    l:SetCode(EFFECT_LOSE_ABILITY)
    x:RegisterEffect(l)
  end)
  c:RegisterEffect(e1)
end]])
  local src = t:put(909971, 0, "signi_center")
  local before = t:card_state(arc)
  t:expect(before.flags == 0 and #before.classes == 1, "처음: 능력 그대로, 클래스 하나(＜天使＞)")
  t:begin(0, PHASE_MAIN)
  t:expect(t:wait(HINT_MAIN))
  t:expect(t:answer(t:action(ACT_ABILITY, src, 0)))
  t:expect(t:wait(HINT_MAIN), "능력 처리 뒤 메인")  -- 리셋 없는 효과라 턴이 넘어가도 남는다
  local after = t:card_state(arc)
  t:expect(after.flags & 2 ~= 0 and after.flags & 1 ~= 0, "능력을 모두 잃었다: flags=" .. after.flags)
  t:expect(#after.classes == 2 and after.classes[1] == before.classes[1], "＜悪魔＞를 더 가진다: " .. #after.classes)
end)
