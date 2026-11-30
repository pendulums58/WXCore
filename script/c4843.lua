-- WXDi-P00-011 タウィル＝シャボネス
-- 【出】：対戦相手のパワー１２０００以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《無》《無》《無》《無》《無》：対戦相手のパワー８０００以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 코스트가 있는 【出】은 발동하지 않아도 된다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}{C}{C}{C}{C}")
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
