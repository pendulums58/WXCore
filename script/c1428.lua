-- WXK03-011 レイラ＝クレジット
-- 【常】：あなたは対戦相手の効果によってダメージを受けず、シグニゾーン以外のあなたの領域にあるカードは、対戦相手の効果によってトラッシュとデッキに移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  -- [の間] 【常】 효과 대미지만. 어택·【アサシン】은 아니다(FAQ 1·11)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_DAMAGE)
  e1:SetValue(aux.DAMAGE.OPP_EFFECT)
  e1:SetRange(LOCATION_KEY)
  e1:SetTargetRange(1,0)
  c:RegisterEffect(e1)
  -- [の間] 【常】 시그니 존 밖의 내 카드는 상대 효과로 트래시·덱으로 가지 않는다
  local e2=aux.NoMoveByOpp(c,nil,aux.LOCATION_NONFIELD+LOCATION_KEY+LOCATION_LRIG+LOCATION_ASSIST+LOCATION_CHEER,LOCATION_TRASH+LOCATION_MDECK)
  e2:SetRange(LOCATION_KEY)
  c:RegisterEffect(e2)
end
