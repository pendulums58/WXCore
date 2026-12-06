-- WX24-P4-056 聖天　セラフィエル
-- 【自】：あなたのターン終了時、あなたの他の白のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x~=e:GetHandler() and x:IsSigni() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    aux.AddPower(e,tc,4000):SetReset(RESET_PHASE+PHASE_END,2)
  end)
  c:RegisterEffect(e1)
end
