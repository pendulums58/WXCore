-- WX25-P1-102 羅原　Lu
-- 【自】：このシグニがバニッシュされたとき、対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。
-- 【自】：対戦相手のターン終了時、このシグニをバニッシュしてもよい。
local s,id=GetID()
function s.initial_effect(c)
  local b1=Effect.CreateEffect(c)
  b1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  b1:SetDescription(aux.Ability(id,0))
  b1:SetCode(EVENT_BANISHED)
  b1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  b1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- 바니시된 이 시그니로 낼 수 있다(FAQ 1)
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then aux.AddPower(e,tc,-5000) end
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
