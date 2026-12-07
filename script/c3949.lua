-- WX25-P1-092 翠将　ヒデナガ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニがそれぞれ共通するクラスを持たない場合、対戦相手のレベル２以下のシグニ１体を対象とし、それのレベル１につき《緑》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local a1=Effect.CreateEffect(c)
  a1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  a1:SetDescription(aux.Ability(id,0))
  a1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  a1:SetRange(LOCATION_SIGNI)
  a1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and aux.NoCommonClass(Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)) end)
  a1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  a1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local cost=string.rep("{G}",tc:GetLevel())
    if Duel.CanPayEna(tp,cost) and Duel.SelectYesNo(tp) and Duel.PayEna(tp,cost) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(a1)
end
