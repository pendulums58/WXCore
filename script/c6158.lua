-- WXEX2-45 肆ノ遊姫　リアダシツ
-- 【自】：このシグニがバニッシュされたとき、あなたのエナゾーンからレベル３以下の＜遊具＞のシグニを１枚まで対象とし、それを場に出す。
-- 【自】《ターン１回》：このシグニがアタックしたとき、あなたのエナゾーンから＜遊具＞のシグニを２枚まで対象とし、それらを手札に加える。
-- 【出】《緑》：このシグニをチアガールにする。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをエナゾーンに置く。
local s,id=GetID()
s.yugu=aux.ClassFilter(0,RACE_YUGU)
function s.initial_effect(c)
  -- 이 시그니가 있던 존이 아니어도 된다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return s.yugu(x) and x:GetLevel()<=3 end,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.yugu,tp,LOCATION_ENA,0,0,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  aux.AddCheer(c,aux.Ability(id,2),"{G}")
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e9)
end
