-- WXDi-P10-027 遊月・ルベライト
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【出】ライフクロス２枚をクラッシュする：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(s.tg)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 자기 라이프 2장(1장 이하면 못 쓴다). 버스트는 바니시한 뒤(FAQ 1·2·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()>=2 end
    Duel.Crush(tp,2)
  end)
  e2:SetTarget(s.tg)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
function s.tg(e,tp,eg,ep,ev,re,r,rp,chk)
  if chk==0 then return true end
  Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
end
