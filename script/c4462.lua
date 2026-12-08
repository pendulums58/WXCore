-- WX26-P2-094 ????? ???
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local kg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_HAND,0,nil)
    local paid=false
    if kg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local dg=Duel.SelectCards(tp,kg,1,1)
      if dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT)>0 then paid=true end
    end
    if not paid then
      local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
      if hg:GetCount()>0 then
        local n=math.min(2,hg:GetCount())
        local dg=Duel.SelectCards(tp,hg,n,n)
        if dg:GetCount()>0 then Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  lb:SetOperation(function(e)
    local tg=Duel.GetTargets()
    if tg then
      for tc in tg:Iter() do
        if tc:IsLocation(LOCATION_SZONE) then Duel.Down(tc,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(lb)
end
