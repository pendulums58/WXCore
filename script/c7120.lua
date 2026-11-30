-- WXK11-049 羅植　ハルザクラ
-- 【自】《ターン１回》：あなたのターンの間、あなたの効果によって対戦相手のシグニ１体が場から手札に移動したとき、【エナチャージ１】をする。
-- ライフバースト：【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_HAND)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetTurnPlayer()~=tp or rp~=tp or r&REASON_EFFECT==0 then return false end
    for x in eg:Iter() do if x:IsSigni() and x:IsPreviousLocation(LOCATION_SZONE) and x:GetPreviousControler()~=tp then return true end end
    return false
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
end
