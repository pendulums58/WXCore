-- WX24-P3-092 幻水　メルルーサ
-- 【起】《ダウン》エナゾーンから＜水獣＞のシグニ１枚をトラッシュに置く：あなたのトラッシュから＜水獣＞のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 코스트로 트래시에 둔 카드도 고를 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local ena=aux.EnaTrashCost(1,aux.ClassFilter(0,RACE_SUIJU))
    if chk==0 then return aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,0) and ena(e,tp,eg,ep,ev,re,r,rp,0) end
    aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,1)
    ena(e,tp,eg,ep,ev,re,r,rp,1)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_SUIJU),tp,LOCATION_TRASH,0,1,1,nil)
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
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then aux.AddPower(e,tc,-12000) end
  end)
  c:RegisterEffect(e2)
end
