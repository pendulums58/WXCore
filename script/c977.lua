-- WX25-P2-100 コードアート　Mウス
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、手札から＜電機＞のシグニを１枚捨ててもよい。そうした場合、ターン終了時まで、それのパワーを－3000する。この効果で青の＜電機＞のシグニを捨てた場合、代わりにターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local denki=aux.ClassFilter(0,RACE_DENKI)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.GetMatchingGroup(denki,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local x=Duel.SelectDiscard(tp,1,1,denki):GetFirst()
    if not x then return end
    local blue=x:IsColor(COLOR_BLUE)
    Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD)
    aux.AddPower(e,tc,blue and -5000 or -3000)
  end)
  c:RegisterEffect(e1)
end
