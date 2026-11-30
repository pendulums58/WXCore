-- WXDi-P01-076 幻獣　ムスザク
-- 【自】：このシグニがアタックしたとき、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
end
