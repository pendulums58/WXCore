-- WX25-P2-106 凶将　リンショウジョ
-- 【起】《ダウン》エナゾーンから＜武勇＞のシグニ１枚をトラッシュに置く：あなたのトラッシュから＜武勇＞のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
local buyu=aux.ClassFilter(0,RACE_BUYU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local ena=Duel.GetMatchingGroup(buyu,tp,LOCATION_ENA,0,nil)
    if chk==0 then return aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,0) and ena:GetCount()>0 end
    aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,1)
    Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_COST)
  end)
  -- 코스트로 트래시에 간 그 시그니도 대상이 된다
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,buyu,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
