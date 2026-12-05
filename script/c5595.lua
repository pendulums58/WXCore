-- WXDi-P11-037 アン - 散リ
-- 【出】：対戦相手のパワー10000以上のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《緑》《無》《無》《無》《無》：対戦相手のパワー10000以上のシグニ１体を対象とし、それをバニッシュする。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
function s.initial_effect(c)
  for i,cost in ipairs{false,"{G}{C}{C}{C}{C}"} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost then e1:SetEnaCost(cost) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(aux.BanishOp)
    c:RegisterEffect(e1)
  end
end
