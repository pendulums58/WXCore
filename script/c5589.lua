-- WXDi-P11-031 カーニバル　-終-
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それを《サーバント　ＺＥＲＯ》にする。
-- 【出】手札を２枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それを《サーバント　ＺＥＲＯ》にする。
-- 【出】《赤》《無》《無》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それを《サーバント　ＺＥＲＯ》にする。
-- （《サーバント　ＺＥＲＯ》はレベル１、＜精元＞、パワー1000、無色で能力を持たないシグニである）
local s,id=GetID()
function s.initial_effect(c)
  -- 걸려 있던 파워 수정·얻은 능력은 이어받지 않고(FAQ 1), 다운·동결은 그대로(FAQ 2)
  for i,cost in ipairs{false,"discard","{R}{C}{C}"} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost=="discard" then e1:SetCost(aux.DiscardCost(2)) elseif cost then e1:SetEnaCost(cost) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.BecomeCopy(tc,aux.SERVANT_ZERO,RESET_PHASE+PHASE_END) end
    end)
    c:RegisterEffect(e1)
  end
end
