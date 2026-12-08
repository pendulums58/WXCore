-- WX26-P2-058 ??????? ??????
local s,id=GetID()
function s.initial_effect(c)
  -- [??] ????????????????????????????????????????????????
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_DAMAGE_REPLACE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) local tp=e:GetHandlerPlayer(); return Duel.GetMatchingGroup(nil,tp,0,LOCATION_LIFE,nil):GetCount()==0 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local cl=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if cl and cl:IsUp() and Duel.SelectYesNo(tp) then
      Duel.Down(cl,REASON_EFFECT)
      if cl:IsDown() then
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if op==0 then
      local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,nil)
      if og:GetCount()>0 then
        local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if sc and sc:IsLocation(LOCATION_SZONE) then Duel.Banish(sc,REASON_EFFECT) end
      end
    else
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
