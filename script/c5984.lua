-- WXDi-P16-040 アザエラ「勝利の拳」
-- 【出】：対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《赤》《無》《無》《無》《無》：対戦相手のライフクロス１枚をクラッシュする。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
function s.initial_effect(c)
  -- 턴 플레이어의 이 능력이 크러시한 라이프 버스트보다 먼저(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,12000) end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}{C}{C}{C}{C}")
  e2:SetOperation(function(e,tp) Duel.Crush(1-tp,1) end)
  c:RegisterEffect(e2)
end
