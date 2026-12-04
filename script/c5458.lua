-- WXDi-P08-078 凶魔　センベロ
-- 【自】：このシグニがコストか効果によって場からトラッシュに置かれたとき、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- 파워 0 이하의 룰 바니시는 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return e:GetHandler():IsPreviousLocation(LOCATION_SZONE) and r&(REASON_COST+REASON_EFFECT)~=0
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
end
