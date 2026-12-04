-- WXDi-P04-063 羅星　ノーマ
-- 【自】：あなたの効果によって対戦相手が手札を１枚捨てたとき、対戦相手のシグニ１体を対象とし、それを凍結する。
-- （凍結されたシグニは次の自分のアップフェイズにアップしない）
local s,id=GetID()
function s.initial_effect(c)
  -- 2장이면 2번(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(s.DiscardedByMe)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e1)
end
-- 「あなたの効果によって対戦相手が手札を１枚捨てたとき」(EVENT_TO_TRASH, 1장마다)
function s.DiscardedByMe(e,tp,eg,ep,ev,re,r,rp)
  local x=eg:GetFirst()
  return rp==tp and r&REASON_DISCARD~=0 and r&REASON_EFFECT~=0 and x:GetOwner()~=tp and x:IsPreviousLocation(LOCATION_HAND)
end
