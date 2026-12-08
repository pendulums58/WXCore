-- WX26-P2-106 ???? ????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local fg=Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_SZONE,0,nil)
    if fg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local pick=Duel.SelectCards(tp,fg,1,1)
      if pick:GetCount()>0 and Duel.SendToTrash(pick,REASON_EFFECT)>0 then
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-5000) end
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_TRASH) then Duel.SendToHand(tc,tp,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
