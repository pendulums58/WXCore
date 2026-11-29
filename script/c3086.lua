-- WX19-066 答英の採点　＃アカペン＃
-- 【自】《ターン１回》：あなたの【自】の【英知】能力が発動したとき、このシグニをアップする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ABILITY_FIRED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re)
    return ep==tp and re and re:IsHasProperty(EFFECT_FLAG_EICHI) and re:IsAbilityType(ABILITY_AUTO)
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then Duel.Up(h) end
  end)
  c:RegisterEffect(e1)
end
