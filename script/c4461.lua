-- WX26-P2-093 ????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return (r&REASON_DISCARD)~=0 and Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN
      and e:GetHandler():IsLocation(LOCATION_TRASH) and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e1)
end
