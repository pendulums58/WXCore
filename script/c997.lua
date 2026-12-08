-- WX26-P2-090 ???????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return (r&REASON_DISCARD)~=0 and Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
      and e:GetHandler():IsLocation(LOCATION_TRASH) and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then Duel.Down(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
