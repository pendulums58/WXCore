-- WXDi-P05-079 凶魔　マルファス
-- 【自】：このシグニがバニッシュされたとき、手札から＜悪魔＞のシグニを２枚捨ててもよい。そうした場合、このシグニをエナゾーンからダウン状態で場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- 빈 존 어디든. 에나가 아닌 곳에 놓였으면 내지 않는다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local f=aux.ClassFilter(0,RACE_AKUMA)
    if not h:IsLocation(LOCATION_ENA) or Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(Duel.SelectDiscard(tp,2,2,f),REASON_EFFECT+REASON_DISCARD)==2 and h:IsLocation(LOCATION_ENA) then Duel.PutOnField(h,tp,false,true) end
  end)
  c:RegisterEffect(e1)
end
