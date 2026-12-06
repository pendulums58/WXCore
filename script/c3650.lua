-- WX24-P4-070 壱ノ遊　ビニールプール
-- 【自】：あなたのアタックフェイズの間、このシグニが場を離れたとき、あなたの手札からレベル１の＜遊具＞のシグニ１枚をダウン状態で場に出してもよい。そのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- 빈 시그니 존 어디에나(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_LEAVE_FIELD)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_ATTACK end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetLevel()==1 and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if x then Duel.PutOnField(x,tp,true,true) end
  end)
  c:RegisterEffect(e1)
end
