-- WX24-P3-062 羅星　ナントロク
-- 【自】：あなたのアタックフェイズ開始時、あなたのデッキの一番上を公開する。その後、そのカードがレベル１のシグニの場合、対戦相手のレベル１のシグニ１体を対象とし、あなたのエナゾーンから＜宇宙＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if not (x and x:IsSigni() and x:GetLevel()==1) then return end
    local tc=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:GetLevel()==1 end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if not tc then return end
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_UCHU),tp,LOCATION_ENA,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_EFFECT)
    Duel.SendToHand(tc)
  end)
  c:RegisterEffect(e1)
end
