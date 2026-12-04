-- WXDi-P06-052 紅魔　アリトン
-- 【自】：このシグニがコストか効果によって場からトラッシュに置かれたとき、対戦相手のパワー5000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 배틀 바니시가 트래시로 바뀐 것은 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return e:GetHandler():IsPreviousLocation(LOCATION_SZONE) and r&(REASON_COST|REASON_EFFECT)~=0 and r&(REASON_BATTLE|REASON_BANISH)==0
  end)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}") and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
