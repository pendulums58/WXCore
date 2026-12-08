-- WX26-P2-044 ???????????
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
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-8000) end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    local tr=Duel.SelectCards(tp,g,0,1)
    if tr:GetCount()>0 then Duel.SendToTrash(tr,REASON_EFFECT) end
    local sg=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and x:IsSigni() and x:IsClass(0,RACE_YUGU) end,nil)
    if sg:GetCount()>0 then
      local add=Duel.SelectCards(tp,sg,0,2)
      if add:GetCount()>0 then Duel.RevealCards(add); Duel.SendToHand(add,tp,REASON_EFFECT) end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
  end)
  c:RegisterEffect(e1)
end
