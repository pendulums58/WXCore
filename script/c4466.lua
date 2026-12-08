-- WX26-P2-098 ?? ???????
local s,id=GetID()
function s.initial_effect(c)
  -- [??] ????????????????????????????????????5000???
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) local tp=e:GetHandlerPlayer();
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_UCHU) end,tp,LOCATION_ENA,0,nil):GetCount()>0
  end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e2)
end
