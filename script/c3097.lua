-- WX19-077 羅菌　ＰＭ
-- 【常】：対戦相手の感染状態のシグニはアップフェイズにアップしない。
-- （【ウィルス】と同じシグニゾーンにあるシグニは感染状態である）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 상대의 감염 상태인 시그니는 업 페이즈에 업하지 않는다(효과로는 업한다)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_UP)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_SZONE)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsInfected() end)
  e1:SetValue(1)
  c:RegisterEffect(e1)
end
