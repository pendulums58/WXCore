-- WXDi-P03-067 羅石　アパタイト
-- 【自】《ターン１回》：このシグニが対戦相手の、能力か効果の対象になったとき、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 바니시하는 효과여도 처리 뒤에 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TARGETED)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return rp~=tp and e:GetHandler():IsLocation(LOCATION_SZONE) end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end
