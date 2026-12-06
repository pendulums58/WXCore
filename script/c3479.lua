-- WX24-P2-068 羅植　モミジ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー5000以下のシグニ１体を対象とし、あなたのエナゾーンから＜植物＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 트래시에 둔 뒤 대상이 5000을 넘으면 바니시하지 못한다(WX24-P2-067 FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_SHOKUBUTSU),tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)
    if tc:GetPower()<=aux.BanishPowerLimit(e,5000) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
