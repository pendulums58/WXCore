-- WX26-P2-108 ?????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local done=false
    local tr=Effect.CreateEffect(h)
    tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    tr:SetCode(EVENT_ATTACK_END)
    tr:SetCondition(function(e2,tp2)
      return not done and h:IsLocation(LOCATION_SZONE)
        and Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp2,LOCATION_SZONE,0,nil):GetCount()>0
    end)
    tr:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    tr:SetOperation(function(e2,tp2)
      done=true
      if h:IsLocation(LOCATION_SZONE) and Duel.SelectYesNo(tp2) and Duel.SendToTrash(h,REASON_EFFECT)>0 then
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e2,tc,-8000) end
      end
    end)
    tr:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(tr,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-5000) end
  end)
  c:RegisterEffect(e2)
end
