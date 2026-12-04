-- WXDi-P04-001 ホワイトヘブン (ピース)
-- 【使用条件】あなたの場に白のルリグが２体以上いる
-- 対戦相手のシグニ１体を対象とし、それをトラッシュに置く。対戦相手のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.count(tp,COLOR_WHITE)>=2 end)
  -- 위에서부터 차례로. 1체뿐이면 둘 다 그것을 대상으로 하고 먼저 트래시에(FAQ 1)
  e1:SetOperation(function(e,tp)
    local a=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if a then Duel.SendToTrash(a,REASON_EFFECT) end
    local b=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if b then Duel.SendToHand(b) end
  end)
  c:RegisterEffect(e1)
end
function s.count(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()
end
