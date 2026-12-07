-- WX25-P1-065 聖天　オフィエル
-- 【自】：あなたのターン終了時、あなたの他の＜天使＞のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋4000する。
-- ライフバースト：対戦相手のルリグ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local t1=Effect.CreateEffect(c)
  t1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  t1:SetDescription(aux.Ability(id,0))
  t1:SetCode(EVENT_TURN_END)
  t1:SetRange(LOCATION_SIGNI)
  t1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  t1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x~=e:GetHandler() and x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  t1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    aux.AddPower(e,tc,4000):SetReset(RESET_PHASE+PHASE_END,2)
  end)
  c:RegisterEffect(t1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK)
  end)
  c:RegisterEffect(lb)
end
