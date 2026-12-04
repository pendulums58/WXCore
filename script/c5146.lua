-- WXDi-P04-031 アト＝イジェクト
-- 【出】：対戦相手のシグニ１体を対象とし、このターン、次にそれがアタックしたとき、そのアタックを無効にする。
-- 【出】《無》《無》：対戦相手のシグニ１体を対象とし、このターン、次にそれがアタックしたとき、そのアタックを無効にする。
local s,id=GetID()
function s.initial_effect(c)
  for i,cost in ipairs{"",'{C}{C}'} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost~="" then e1:SetEnaCost(cost) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then s.NegateNextAttackOf(e,tp,tc) end
    end)
    c:RegisterEffect(e1)
  end
end
-- 「このターン、次にそれがアタックしたとき、そのアタックを無効にする」([の間] 이 턴, 그 시그니의 다음 어택 한 번)
function s.NegateNextAttackOf(e,tp,tc)
  local fid=tc:GetFieldID()
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ATTACK)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e2,tp2,eg) local x=eg:GetFirst() return x==tc and x:GetFieldID()==fid end)
  e1:SetOperation(function() Duel.NegateAttack() end)
  e1:SetReset(RESET_PHASE+PHASE_END)
  Duel.RegisterEffect(e1,tp)
end
