-- WX26-P2-086 ??? ??
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local hg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_HAND,0,nil)
    if chk==0 then return true end
    local dg=hg:GetCount()>0 and Duel.SelectCards(tp,hg,0,math.min(2,hg:GetCount())) or Group.CreateGroup()
    local n=dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_COST) or 0
    e:SetLabel(n)
    return true
  end)
  e1:SetOperation(function(e,tp)
    local n=e:GetLabel()
    if n>0 then Duel.Draw(tp,n) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Down(tc,REASON_EFFECT) Duel.Freeze(tc) end
    local oh=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    if oh:GetCount()>0 then
      local dg=Duel.SelectCards(1-tp,oh,1,1)
      if dg:GetCount()>0 then Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(lb)
end
