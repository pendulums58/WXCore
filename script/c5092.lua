-- WXDi-P03-056 羅石　ルベライト
-- 【自】《ターン１回》：このシグニが対戦相手のシグニの、能力か効果の対象になったとき、その対戦相手のシグニをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상으로 하지 않으므로 【シャドウ】도 바니시. 이것이 바니시된 뒤에도 발동(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TARGETED)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    local src=re and re:GetHandler()
    return rp~=tp and e:GetHandler():IsLocation(LOCATION_SZONE) and src~=nil and src:IsSigni()
  end)
  e1:SetOperation(function(e,tp,eg,ep,ev,re)
    local src=re:GetHandler()
    if src:IsLocation(LOCATION_SZONE) and src:GetControler()~=tp then Duel.Banish(src) end
  end)
  c:RegisterEffect(e1)
end
