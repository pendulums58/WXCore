-- WXDi-P16-072 蒼魔　ムルムルン
-- 【自】：このカードがコストか効果によって捨てられたとき、《無》を支払ってもよい。そうした場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_DISCARD~=0 and r&(REASON_COST+REASON_EFFECT)~=0 and r&REASON_GUARD==0 and e:GetHandler():IsPreviousLocation(LOCATION_HAND)
  end)
  e1:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
