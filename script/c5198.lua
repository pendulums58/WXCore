-- WXDi-P05-005 Don’t　STOP! (ピース)
-- （ピースはあなたの場にルリグが３体いると使用できる）
-- このゲームの間、あなたは以下の能力を得る。
-- 『【常】：対戦相手は追加で手札を１枚捨てるか《無》を支払わないかぎり【ガード】ができない。』
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    -- [の間] 「このゲームの間」 가드 한 번마다 패 1장이나 《無》
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GUARD_COST)
    e1:SetLabel(GUARD_COST_TAX)
    e1:SetTargetRange(0,1)
    e1:SetValue(1)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
