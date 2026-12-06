-- WXDi-P15-068 羅原　ミルルン//THE DOOR
-- 【自】：このシグニがアタックしたとき、このターンにあなたが《コインアイコン》を合計２枚以上支払っていた場合、【エナチャージ１】をする。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetCoinsPaid(tp)>=2 end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
end
