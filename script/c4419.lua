-- WX26-P2-048 ?????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetBet(1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local bet=Duel.GetBetCount()>0
    Duel.SelectTarget(tp,function(x) return (x:IsType(TYPE_LRIG) or x:IsSigni()) and (bet or x:GetLevel()<=2) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
  end)
  c:RegisterEffect(e1)
end
