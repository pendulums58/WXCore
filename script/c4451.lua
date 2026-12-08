-- WX26-P2-082 ?? ?????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return eg1:GetCount()>=2 end
    local picks=Duel.SelectCards(tp,eg1,2,2)
    return picks:GetCount()==2 and Duel.SendToTrash(picks,REASON_COST)==2
  end)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [??] ???????????????????????????????????
      local as=Effect.CreateEffect(h)
      as:SetType(EFFECT_TYPE_SINGLE)
      as:SetCode(EFFECT_ASSASSIN)
      as:SetValue(function(e2,d) return d and d:GetPower()==e2:GetHandler():GetPower() end)
      as:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(as)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(lb)
end
