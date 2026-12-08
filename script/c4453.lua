-- WX26-P2-084 ?????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_UCHU) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      local tr=Effect.CreateEffect(e:GetHandler())
      tr:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      tr:SetCode(EVENT_ATTACK)
      tr:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,0,LOCATION_SZONE,1,1,nil)
      end)
      tr:SetOperation(function(e2)
        local sc=Duel.GetFirstTarget()
        if sc and sc:IsLocation(LOCATION_SZONE) then Duel.Banish(sc,REASON_EFFECT) end
      end)
      tr:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(tr)
    end
  end)
  c:RegisterEffect(e1)
  -- [??] ??????????????????????????????????????????????????
  local e2a=Effect.CreateEffect(c)
  e2a:SetType(EFFECT_TYPE_SINGLE)
  e2a:SetDescription(aux.Ability(id,1))
  e2a:SetCode(EFFECT_TREAT_SIGNI)
  e2a:SetRange(LOCATION_MDECK+LOCATION_TRASH)
  c:RegisterEffect(e2a)
  local e2b=Effect.CreateEffect(c)
  e2b:SetType(EFFECT_TYPE_SINGLE)
  e2b:SetCode(EFFECT_ANY_LEVEL)
  e2b:SetRange(LOCATION_MDECK+LOCATION_TRASH)
  e2b:SetValue(1<<1)
  c:RegisterEffect(e2b)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
