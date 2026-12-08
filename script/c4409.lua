-- WX26-P2-038 ????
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
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    local sg=g:Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_UCHU) end,nil)
    if sg:GetCount()>0 then
      local add=Duel.SelectCards(tp,sg,0,2)
      if add:GetCount()>0 then Duel.RevealCards(add); Duel.SendToHand(add,tp,REASON_EFFECT) end
    end
    local rem=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rem:GetCount()>0 then
      local bot=Duel.SelectCards(tp,rem,0,rem:GetCount())
      if bot:GetCount()>0 then Duel.SendToDeckBottom(bot) end
      local top=rem:Filter(function(x) return not bot:IsContains(x) end,nil)
      if top:GetCount()>0 then aux.ToDeckTopInOrder(tp,top) end
    end
  end)
  c:RegisterEffect(e1)
end
