-- WX24-P3-071 紅美　トウロウ
-- 【起】《ダウン》エナゾーンから＜美巧＞のシグニ１枚をトラッシュに置く：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local ena=aux.EnaTrashCost(1,aux.ClassFilter(0,RACE_BIKOU))
    if chk==0 then return aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,0) and ena(e,tp,eg,ep,ev,re,r,rp,0) end
    aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,1)
    ena(e,tp,eg,ep,ev,re,r,rp,1)
  end)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
