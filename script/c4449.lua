-- WX26-P2-080 ?? ??????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp
      and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_UCHU) and x:CanBeLevel(1) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
      and Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()>=2
  end)
  e1:SetOperation(function(e,tp)
    local oe=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if oe:GetCount()>0 then
      local pick=Duel.SelectCards(1-tp,oe,1,1):GetFirst()
      if pick then Duel.SendToTrash(pick,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    -- [??] ???????????????????????????????
    local nd=Effect.CreateEffect(e:GetHandler())
    nd:SetType(EFFECT_TYPE_FIELD)
    nd:SetCode(EFFECT_NO_DAMAGE)
    nd:SetTargetRange(1,0)
    nd:SetValue(function(e2,src) return src and src:IsType(TYPE_LRIG) and src:GetControler()==1-tp end)
    nd:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(nd,tp)
  end)
  c:RegisterEffect(lb)
end
