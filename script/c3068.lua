-- WX19-046 極盾　デュエリ
-- 【常】：対戦相手のターンの間、このシグニは対戦相手のルリグとシグニの効果を受けない。
-- 【常】：対戦相手のターンの間、あなたのライフクロスはダメージ以外によってクラッシュされない。
-- 【常】：対戦相手の効果によって、あなたはダメージを受けず、あなたのライフクロスは他の領域に移動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 셋
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_IMMUNE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,sc,sp) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and sp~=e:GetHandlerPlayer() and (sc:IsSigni() or sc:IsType(TYPE_LRIG)) end)
  c:RegisterEffect(e1)
  -- 상대 턴 동안 대미지 말고는 크러시되지 않는다
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_CANNOT_CRUSH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(1,0)
  e2:SetValue(CRUSH_NON_DAMAGE)
  e2:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e2)
  -- 상대 효과로 대미지를 받지 않고, 라이프 클로스는 다른 영역으로 가지 않는다
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EFFECT_NO_DAMAGE)
  e3:SetValue(aux.DAMAGE.OPP_EFFECT)
  e3:SetRange(LOCATION_SZONE)
  e3:SetTargetRange(1,0)
  c:RegisterEffect(e3)
  local e4=aux.NoMoveByOpp(c,nil,LOCATION_LIFE,0)
  e4:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e4)
end
