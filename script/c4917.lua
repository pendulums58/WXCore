-- WXDi-P01-016 DJ.LOVIT-BEATJUG
-- 【出】：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《赤》《無》《無》《無》《無》：対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  for i,cost in ipairs({false,"{R}{C}{C}{C}{C}"}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost then e1:SetEnaCost(cost) end
    e1:SetTarget(aux.BanishPowerTarget(10000))
    e1:SetOperation(aux.BanishOp)
    c:RegisterEffect(e1)
  end
end
