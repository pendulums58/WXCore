-- WXDi-P02-080 連奏
-- 【エナチャージ３】をする。（あなたのデッキの上からカードを３枚エナゾーンに置く）
local s,id=GetID()
function s.initial_effect(c)
  -- 덱이 모자라면 있는 만큼(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(aux.EnaChargeOp(3))
  c:RegisterEffect(e1)
end
