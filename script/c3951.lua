-- WX25-P1-094 弍ノ遊　スベリダイ
-- 【出】：あなたのエナゾーンにあるシグニが持つクラスが合計３種類以上ある場合、あなたのエナゾーンから緑のシグニを１枚まで対象とし、それを場に出す。
-- ライフバースト：【エナチャージ２】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return aux.ClassCount(Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_ENA,0,nil))>=3 end)
  e1:SetOperation(function(e,tp)
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsColor(COLOR_GREEN) end,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if x then Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,2)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if x then Duel.SendToHand(x) end
  end)
  c:RegisterEffect(lb)
end
