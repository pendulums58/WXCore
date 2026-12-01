-- WXDi-P03-047 聖天　アグライア
-- 【自】：このシグニがアタックしたとき、手札から＜天使＞のシグニを２枚捨ててもよい。そうした場合、カードを３枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local f=aux.ClassFilter(0,RACE_TENSHI)
    if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,2,2,f),REASON_EFFECT+REASON_DISCARD)==2 then Duel.Draw(tp,3) end
  end)
  c:RegisterEffect(e1)
end
