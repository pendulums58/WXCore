-- WXDi-P06-072 幻獣　ポニー
-- 【自】《ターン１回》：あなたのパワー8000以上のシグニが対戦相手のシグニ１体をバニッシュしたとき、《無》を支払ってもよい。そうした場合、カードを１枚引く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《無》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니 자신도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local b=Duel.GetBanisher()
    local x=eg:GetFirst()
    return b and b:GetControler()==tp and b:IsSigni() and b:GetPower()>=8000 and x and x:GetOwner()~=tp
  end)
  e1:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}{C}") and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
