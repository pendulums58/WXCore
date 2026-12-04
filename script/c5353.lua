-- WXDi-P07-031 メル・オーバーラン
-- 【出】：対戦相手のパワー10000以上のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《緑》《無》《無》《無》《無》：あなたのいずれかのシグニよりパワーの低い対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 내 시그니 중 가장 높은 파워보다 낮은 것(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{G}{C}{C}{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local top
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
      if not top or x:GetPower()>top then top=x:GetPower() end
    end
    if top then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<top end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
