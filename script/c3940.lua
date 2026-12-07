-- WX25-P1-083 羅原　Hf
-- 【自】：このシグニがバニッシュされたとき、対戦相手は手札を１枚捨てる。
-- 【自】：対戦相手のターン終了時、このシグニをバニッシュしてもよい。
local s,id=GetID()
function s.initial_effect(c)
  local b1=Effect.CreateEffect(c)
  b1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  b1:SetDescription(aux.Ability(id,0))
  b1:SetCode(EVENT_BANISHED)
  b1:SetOperation(function(e,tp)
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(b1)
  local t2=Effect.CreateEffect(c)
  t2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  t2:SetDescription(aux.Ability(id,1))
  t2:SetCode(EVENT_TURN_END)
  t2:SetRange(LOCATION_SIGNI)
  t2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  t2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.SelectYesNo(tp) then Duel.Banish(h) end
  end)
  c:RegisterEffect(t2)
end
