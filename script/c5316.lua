-- WXDi-P06-070 壱ノ公遊　ウンテイ
-- 【自】：このシグニがアタックしたとき、このターンにこのシグニがエナゾーンから場に出ていた場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsEnteredThisTurn() and h:IsPreviousLocation(LOCATION_ENA) then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
end
