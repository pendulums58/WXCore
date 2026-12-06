-- WX24-P2-081 羅植　ボンサイ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜植物＞のシグニがある場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    local h=e:GetHandler()
    return Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_SHOKUBUTSU) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
end
