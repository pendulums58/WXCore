-- WX26-P2-042 ????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToEna(tc,1-tp,REASON_EFFECT) end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then
      local sg=g:Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,nil)
      if sg:GetCount()>0 then
        local c1=Duel.SelectCards(tp,sg,0,1):GetFirst()
        if c1 then Duel.RevealCards(c1); Duel.SendToHand(c1,tp,REASON_EFFECT) end
      end
      local sg2=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and x:IsSigni() and x:IsClass(0,RACE_EICHI) end,nil)
      if sg2:GetCount()>0 and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 then
        local c2=Duel.SelectCards(tp,sg2,0,1):GetFirst()
        if c2 then Duel.PutOnField(c2,tp) end
      end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
    end
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_SZONE,0,nil)
    if eg1:GetCount()>0 then
      local sc=Duel.SelectCards(tp,eg1,1,1):GetFirst()
      if sc then
        local n=Duel.AnnounceNumber(tp,0,3)
        aux.AddPower(e,sc,n*1000)
      end
    end
  end)
  c:RegisterEffect(e1)
end
