-- WXDi-P09-049 コードメイズ　キョウシュウ
-- 【常】：対戦相手のターンの間、このシグニは【シャドウ（レベル１）】を得る。（このシグニは対戦相手のレベル１のルリグとレベル１のシグニによって対象にされない）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 레벨 1 시그니의 라이프 버스트도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(function(e,x) return x and (x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) and x:GetLevel()==1 end)
  c:RegisterEffect(e1)
end
