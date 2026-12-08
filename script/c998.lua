-- WX26-P2-099 ?? ????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x~=e:GetHandler() and x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local n=Duel.AnnounceNumber(tp,0,3)
    if tc and tc:IsLocation(LOCATION_SZONE) then
      aux.AddPower(e,tc,n*1000)
      if tc:GetPower()%5000==0 then Duel.EnaCharge(tp,1) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [??] ??????????????????5000???????????
      local la=Effect.CreateEffect(h)
      la:SetType(EFFECT_TYPE_SINGLE)
      la:SetCode(EFFECT_LANCER)
      la:SetValue(function(e2,d) return d and d:GetPower()<=5000 end)
      la:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(la)
    end
  end)
  c:RegisterEffect(e2)
end
