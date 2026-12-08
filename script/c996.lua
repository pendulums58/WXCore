-- WX26-P2-079 ?? ?????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_UCHU) end,tp,LOCATION_ENA,0,nil)
    if eg1:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local pick=Duel.SelectCards(tp,eg1,1,1)
    if pick:GetCount()==0 or Duel.SendToTrash(pick,REASON_EFFECT)==0 then return end
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if op==0 then
      local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,nil)
      if og:GetCount()>0 then
        local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if sc and sc:IsLocation(LOCATION_SZONE) then Duel.Banish(sc,REASON_EFFECT) end
      end
    else
      if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:CanBeLevel(1) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then
        local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SZONE,nil)
        if og:GetCount()>0 then
          local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
          if sc and sc:IsLocation(LOCATION_SZONE) then Duel.Banish(sc,REASON_EFFECT) end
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
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=2000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
