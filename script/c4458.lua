-- WX26-P2-089 ?? ?????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local hg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_HAND,0,nil)
    if chk==0 then return hg:GetCount()>0 end
    local dg=Duel.SelectCards(tp,hg,1,1)
    return dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_COST)>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      local other=Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
      aux.AddPower(e,tc,other and -5000 or -3000)
    end
  end)
  c:RegisterEffect(e1)
end
