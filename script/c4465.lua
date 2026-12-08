-- WX26-P2-097 ?? ????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    -- [??] ??????????????????????????????????????2000??
    local fg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_SZONE,0,nil)
    for tc in fg:Iter() do
      local up=Effect.CreateEffect(e:GetHandler())
      up:SetType(EFFECT_TYPE_SINGLE)
      up:SetCode(EFFECT_UPDATE_POWER)
      up:SetValue(2000)
      up:SetReset(RESET_PHASE+PHASE_END,2)
      tc:RegisterEffect(up)
    end
  end)
  c:RegisterEffect(e1)
end
