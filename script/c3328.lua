-- WX24-D4-25 芽吹
-- 【エナチャージ２】をする。《リコレクトアイコン》［５枚以上］その後、追加であなたのエナゾーンから緑のシグニを１枚まで対象とし、それを場に出す。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local rc=recollect(tp,5)
    Duel.EnaCharge(tp,2)
    if not rc then return end
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsColor(COLOR_GREEN) end,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if not (Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 and Duel.PutOnField(x,tp)) then Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e2)
end
