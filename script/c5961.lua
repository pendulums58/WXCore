-- WXDi-P16-005 キラキラ・ブルー
-- 【使用条件】あなたの場に青のルリグがいる
-- あなたの場に青のルリグが２体以上いるかぎり、このピースの使用コストはあなたの場にいる青のルリグ１体につき《青×1》減る。
-- 対戦相手のすべてのルリグとシグニをダウンし凍結する。次の対戦相手のドローフェイズの間、対戦相手はカードを合計１枚までしか引けない。
local s,id=GetID()
function s.n(tp) return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLUE) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.n(tp)>0 end)
  -- [の間] 2체 이상일 때 1체당 《U》 하나씩 줄인다(없는 기호는 그대로)
  aux.SetCostBy(e1,function(e,tp,base)
    local n=s.n(tp)
    if n<2 then return base end
    for _=1,n do base=base:gsub("{U}","",1) end
    return base
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_SZONE+LOCATION_LRIG+LOCATION_ASSIST,nil)
    for x in g:Iter() do
      Duel.Down(x,REASON_EFFECT)
      Duel.Freeze(x)
    end
    local nxt=Duel.GetTurnCount()+1
    -- [の間] 次の対戦相手のドローフェイズの間
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DRAW_LIMIT)
    e1:SetTargetRange(0,1)
    e1:SetValue(1)
    e1:SetCondition(function() return Duel.GetTurnCount()==nxt and Duel.GetPhase()==PHASE_DRAW end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
