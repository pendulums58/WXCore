-- WX26-P2-112 ?????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(op)
    if op==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_TRASH,0,1,1,nil)
    else
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_SZONE,0,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if e:GetLabel()==0 then
      if tc and tc:IsLocation(LOCATION_TRASH) and (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) then Duel.PutOnField(tc,tp) end
    else
      if tc and tc:IsLocation(LOCATION_SZONE) then
        local tr=Effect.CreateEffect(e:GetHandler())
        tr:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
        tr:SetCode(EVENT_LEAVE_FIELD)
        tr:SetCondition(function(e2) return e2:GetHandler():IsLocation(LOCATION_TRASH) end)
        tr:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
          if chk==0 then return true end
          Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:GetLevel()<=2 end,tp2,LOCATION_TRASH,0,0,1,nil)
        end)
        tr:SetOperation(function(e2,tp2)
          local sc=Duel.GetFirstTarget()
          if sc and sc:IsLocation(LOCATION_TRASH) and (Duel.GetMatchingGroup(nil,tp2,LOCATION_SZONE,0,nil):GetCount()<3) then
            Duel.PutOnField(sc,tp2,false,false,true)
          end
        end)
        tr:SetReset(RESET_PHASE+PHASE_END)
        tc:GrantEffect(tr)
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
