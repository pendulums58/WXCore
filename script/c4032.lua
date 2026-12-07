-- WX25-P2-067 羅星　アクイラ
-- 【自】：あなたのアタックフェイズ開始時、あなたのエナゾーンから＜宇宙＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、以下の２つから１つを選ぶ。
-- ①対戦相手のパワー3000以下のシグニ１体を対象とし、それを手札に戻す。
-- ②あなたの場にレゾナがある場合、対戦相手のパワー8000以下のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local ena=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_UCHU),tp,LOCATION_ENA,0,nil)
    if ena:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_EFFECT)
    local m
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then m=3000
    elseif Duel.GetMatchingGroup(function(x) return aux.IsResona(x,tp) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0 then m=8000
    else return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
