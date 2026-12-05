-- WXDi-P12-028 レイラ・ザ・ファング
-- 【出】手札を３枚捨てる：対戦相手のライフクロス１枚をクラッシュする。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
function s.initial_effect(c)
  -- 크러시된 카드의 라이프 버스트는 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(3))
  e1:SetOperation(function(e,tp) Duel.Crush(1-tp,1) end)
  c:RegisterEffect(e1)
end
