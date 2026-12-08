-- WX26-P2-105 ??? ????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_ATTACK and eg
      and eg:Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:GetOwner()==tp and x:IsLocation(LOCATION_TRASH) end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:GetLevel()==1 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_ENA,0,nil)
    if eg1:GetCount()>0 and Duel.SelectYesNo(tp) then
      local pick=Duel.SelectCards(tp,eg1,1,1)
      if pick:GetCount()>0 and Duel.SendToTrash(pick,REASON_EFFECT)>0 then
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsLocation(LOCATION_TRASH) and (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) then
          Duel.PutOnField(tc,tp,false,false,true)
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-2000) end
  end)
  c:RegisterEffect(e2)
end
