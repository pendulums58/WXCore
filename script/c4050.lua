-- WX25-P2-088 蒼将　レンパ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手は手札を１枚捨てる。対戦相手の場に凍結状態のシグニがある場合、代わりに対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsFrozen() end,tp,0,LOCATION_SIGNI,nil):GetCount()==0 then aux.Discard(1-tp,1) return end
    local hand=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if hand:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,hand,1,1),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
end
