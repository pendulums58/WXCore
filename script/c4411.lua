-- WX26-P2-040 ???????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      local opp=1-tp
      local oh=Duel.GetMatchingGroup(nil,opp,LOCATION_HAND,0,nil)
      local paid=false
      if oh:GetCount()>=2 and Duel.SelectYesNo(opp) then
        local dg=Duel.SelectCards(opp,oh,2,2)
        if dg:GetCount()==2 and Duel.SendToTrash(dg,REASON_EFFECT+REASON_DISCARD)==2 then paid=true end
      end
      if not paid then aux.AddPower(e,tc,-12000) end
    end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    local sg=g:Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,nil)
    if sg:GetCount()>0 then
      local add=Duel.SelectCards(tp,sg,0,2)
      if add:GetCount()>0 then Duel.RevealCards(add); Duel.SendToHand(add,tp,REASON_EFFECT) end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
  end)
  c:RegisterEffect(e1)
end
