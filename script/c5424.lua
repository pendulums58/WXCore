-- WXDi-P08-029 リル・抜刀
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ゲーム１回》《赤》《無》《無》：対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local tg=function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end
  -- 강제(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(tg)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_ASSIST)
  e2:SetCountLimit(1,true)
  e2:SetEnaCost("{R}{C}{C}")
  e2:SetTarget(tg)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
