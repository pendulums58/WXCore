-- WXDi-P01-054 紅将　ガクヒ
-- 【起】《ダウン》：対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。このシグニのパワーが5000以上の場合、代わりに対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=e:GetHandler():GetPower()>=5000 and 5000 or 2000
    aux.BanishPowerTarget(n)(e,tp,eg,ep,ev,re,r,rp,chk)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
