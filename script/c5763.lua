-- WXDi-P13-074 コードイート　コーヒー//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、あなたのアップ状態の《ディソナアイコン》のシグニ２体をダウンしてもよい。そうした場合、カードを１枚引き、対戦相手は手札を１枚捨てる。その後、あなたは対戦相手のシグニ１体を対象とし、それを凍結する。
-- （凍結されたシグニは次の自分のアップフェイズにアップしない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SZONE,0,nil)
    if g:GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)
    Duel.Draw(tp,1)
    aux.Discard(1-tp,1)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e1)
end
