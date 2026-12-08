-- WX26-P2-046 ????????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,7)
    if g:GetCount()==0 then return end
    local sg=g:Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,nil)
    local added=Group.CreateGroup()
    if sg:GetCount()>0 then
      added=Duel.SelectCards(tp,sg,0,2)
      if added:GetCount()>0 then Duel.RevealCards(added); Duel.SendToHand(added,tp,REASON_EFFECT) end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
    if added:GetCount()==2 then
      local list={}
      for x in added:Iter() do list[#list+1]=x end
      if (list[1]:GetColor() & list[2]:GetColor())==0 then
        local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SZONE,nil)
        if og:GetCount()>0 then
          local tc=Duel.SelectCards(tp,og,1,1):GetFirst()
          if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
end
