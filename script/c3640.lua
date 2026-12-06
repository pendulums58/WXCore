-- WX24-P4-060 羅星　フーシャ
-- 【自】：あなたのターン終了時、あなたのデッキの一番上を公開する。そのカードがレベル１のシグニの場合、次の対戦相手のターン終了時まで、このシグニのパワーを＋7000する。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    local h=e:GetHandler()
    -- [まで] 次の対戦相手のターン終了時まで
    if x and x:IsSigni() and x:GetLevel()==1 and h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,7000):SetReset(RESET_PHASE+PHASE_END,2) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
