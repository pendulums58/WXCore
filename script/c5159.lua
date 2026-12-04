-- WXDi-P04-048 聖将　ギエン
-- 【常】：このシグニは中央のシグニゾーンにあるかぎり、【シャドウ（レベル３のシグニ）】を得る。（このシグニは対戦相手のレベル３のシグニによって対象にされない）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 레벨 3 시그니의 라이프 버스트도 막는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return e:GetHandler():IsInZone("signi_center") end)
  e1:SetValue(function(e,x) return x and x:IsSigni() and x:GetLevel()==3 end)
  c:RegisterEffect(e1)
end
