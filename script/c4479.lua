-- WX26-P2-114 ?????????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    local sg=g:Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,nil)
    local c1=nil
    if sg:GetCount()>0 then
      c1=Duel.SelectCards(tp,sg,1,1):GetFirst()
      if c1 then Duel.RevealCards(c1); Duel.SendToHand(c1,tp,REASON_EFFECT) end
    end
    if c1 then
      local sg2=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and x:IsSigni() and x:IsClass(0,RACE_TENSHI) and (x:GetColor() & c1:GetColor())==0 end,nil)
      if sg2:GetCount()>0 then
        local c2=Duel.SelectCards(tp,sg2,0,1):GetFirst()
        if c2 then Duel.SendToEna(c2,tp,REASON_EFFECT) end
      end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    local sg=g:Filter(function(x) return x:IsSigni() end,nil)
    if sg:GetCount()>0 then
      local pick=Duel.SelectCards(tp,sg,1,1):GetFirst()
      if pick then
        Duel.RevealCards(pick)
        if Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 and Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then
          Duel.PutOnField(pick,tp)
        else
          Duel.SendToHand(pick,tp,REASON_EFFECT)
        end
      end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
  end)
  c:RegisterEffect(lb)
end
