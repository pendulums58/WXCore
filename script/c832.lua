-- WXDi-P06-006 Garden of Singularity (ピース)
-- カードを１枚引く。このゲームの間、あなたは以下の能力を得る。
-- 『【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりに手札を３枚捨ててもよい。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 패 3장은 플레이어의 행동이라 「効果によって捨てた」가 아니다(FAQ 1)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    -- [の間] 「このゲームの間」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GUARD_COST)
    e1:SetLabel(GUARD_COST_BY_THREE)
    e1:SetValue(1)
    e1:SetTargetRange(1,0)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
