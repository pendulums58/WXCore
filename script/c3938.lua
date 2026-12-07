-- WX25-P1-081 羅原　At
-- 【自】：このシグニがバニッシュされたとき、カードを１枚引く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local b1=Effect.CreateEffect(c)
  b1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  b1:SetDescription(aux.Ability(id,0))
  b1:SetCode(EVENT_BANISHED)
  b1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(b1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    Duel.Down(tc)
    Duel.Freeze(tc)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(lb)
end
