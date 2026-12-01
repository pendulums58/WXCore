-- WXDi-P03-053 コードメイズ　ヒメジジョ
-- 【常】：対戦相手のターンの間、対戦相手は、シグニの能力かシグニの効果で対象を選ぶ際、可能ならばこのシグニを対象とする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 시그니의 라이프 버스트도. 「…まで」면 고르지 않아도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MUST_TARGET)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e1)
end
