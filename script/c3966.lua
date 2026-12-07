-- WX25-P1-109 幻怪　デュラハン
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたがアーツを使用していた場合、対戦相手のシグニ１体を対象とし、《黒》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－8000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  local a1=Effect.CreateEffect(c)
  a1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  a1:SetDescription(aux.Ability(id,0))
  a1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  a1:SetRange(LOCATION_SIGNI)
  a1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetArtsUsedCount(tp)>0 end)
  a1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  a1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") then aux.AddPower(e,tc,-8000) end
  end)
  c:RegisterEffect(a1)
end
