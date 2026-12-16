-- WX26-P2-075 ?? ????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local hg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_UCHU) end,tp,LOCATION_HAND,0,nil)
    if chk==0 then return hg:GetCount()>0 end
    local dg=Duel.SelectCards(tp,hg,1,1)
    return dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_COST)>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()==0 then return end
    local dg=Duel.SelectCards(tp,hg,0,math.min(3,hg:GetCount()))
    if dg:GetCount()>0 then
      local n=Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT)
      if n>0 then Duel.Draw(tp,n) end
    end
  end)
  c:RegisterEffect(e2)
end
