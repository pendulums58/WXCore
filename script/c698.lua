-- WXDi-P01-046 聖将　チョウウン
-- 【常】《相手ターン》：このシグニは【シャドウ（レベル２以下のシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】《相手ターン》 레벨 2 이하 시그니의 라이프 버스트도 막는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(function(e,x) return x:IsSigni() and x:GetLevel()<=2 end)
  c:RegisterEffect(e1)
end
