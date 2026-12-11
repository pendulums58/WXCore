-- WXDi-D05-009 バン＝クレッシェンド
-- 【出】：【エナチャージ２】
local s,id=GetID()
function s.initial_effect(c)
  -- 강제. 덱이 모자라면 있는 만큼(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(aux.EnaChargeOp(2))
  c:RegisterEffect(e1)
end
