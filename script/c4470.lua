-- WX26-P2-104 ??
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_ENA) and (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) then Duel.PutOnField(tc,tp) end
    local fg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_SZONE,0,nil)
    if fg:GetCount()>0 then
      local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_SZONE,0,1,1,nil):GetFirst()
      local n=Duel.AnnounceNumber(tp,0,3)
      if sc and sc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,sc,n*1000) end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_ENA,0,nil)
    if eg1:GetCount()>0 then
      local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
      if sc and sc:IsLocation(LOCATION_ENA) then
        if (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) and Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then
          Duel.PutOnField(sc,tp)
        else
          Duel.SendToHand(sc,tp,REASON_EFFECT)
        end
      end
    end
  end)
  c:RegisterEffect(lb)
end
