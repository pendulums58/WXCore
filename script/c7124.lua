-- WXK11-053 コードライド　トレインキャノン
-- 【ライズ】それぞれレベルの異なるあなたの赤のシグニ３体の上に置く
-- 【常】：【アサシン】【ダブルクラッシュ】
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 3체를 한 존에 겹치고 그 위에 놓는다(FAQ 1)
  aux.AddRise(c,function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,3,aux.DistinctLevels)
  -- [の間] 【常】 「～を得る」가 아니라 「能力を得られない」와 상관없다(FAQ 2)
  for _,code in ipairs{EFFECT_ASSASSIN,EFFECT_DOUBLE_CRUSH} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(code)
    e1:SetRange(LOCATION_SZONE)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
