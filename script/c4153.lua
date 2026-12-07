-- WX25-P3-086 アイン＝ヒョウモンダコ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜毒牙＞のシグニがある場合、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_DOKUGA),tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0 end)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
end
