-- WX26-P2-006 ?????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)))
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local g=Duel.GetDecktopGroup(tp,5)
      if g:GetCount()==0 then return end
      local p1=Duel.SelectCards(tp,g,0,2)
      local rem=g:Filter(function(x) return not p1:IsContains(x) end,nil)
      local ug=rem:Filter(function(x) return x:IsColor(COLOR_BLUE) end,nil)
      local p2=ug:GetCount()>0 and Duel.SelectCards(tp,ug,0,1) or Group.CreateGroup()
      local to_ena=Group.CreateGroup()
      for x in p1:Iter() do to_ena:AddCard(x) end
      for x in p2:Iter() do to_ena:AddCard(x) end
      if to_ena:GetCount()>0 then Duel.SendToEna(to_ena,tp,REASON_EFFECT) end
      local rest=g:Filter(function(x) return not to_ena:IsContains(x) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
    else
      if Duel.CanPayEna(tp,"{U}{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{U}{C}{C}") then
        local ol=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
        if not ol then return end
        local lv=ol:GetLevel()
        local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SZONE,nil)
        for tc in og:Iter() do Duel.Down(tc,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
