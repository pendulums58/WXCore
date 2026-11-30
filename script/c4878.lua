-- WXDi-P00-051 紅魔　ビュレト
-- 【出】《赤》《無》：このシグニよりパワーの低い対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のパワー１２０００以下のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{R}{C}")
  -- 이 시그니의 파워는 【常】으로 더해진 뒤의 값(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local p=e:GetHandler():GetPower()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<p end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(12000))
  e2:SetOperation(s.paybanish("{R}{C}"))
  c:RegisterEffect(e2)
end
function s.paybanish(cost)
  return function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,cost) or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,cost) then Duel.Banish(tc) end
  end
end
