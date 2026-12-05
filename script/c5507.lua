-- WXDi-P09-075 ドライ＝スカンク
-- 【自】：各ターン終了時、対戦相手のパワー10000以上のシグニ１体を対象とし、《緑》を支払ってもよい。そうした場合、それをバニッシュする。
-- 【自】：アタックフェイズの間、このシグニがバニッシュされたとき、対戦相手のパワー10000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
s.big=function(x) return x:IsSigni() and x:GetPower()>=10000 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.big,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    if not Duel.CanPayEna(tp,"{G}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{G}") then return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e1)
  -- 배틀로 바니시돼도(FAQ 1). 양쪽 턴의 어택 페이즈
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetCondition(function() return Duel.GetPhase()==PHASE_ATTACK end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.big,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
