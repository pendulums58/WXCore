-- WXDi-P16-003 純白の防壁
-- 【使用条件】あなたの場に白のルリグがいる
-- あなたの場に白のルリグが２体以上いるかぎり、このピースの使用コストはあなたの場にいる白のルリグ１体につき《白×1》減る。
-- 【ルリグバリア】２つを得る。（あなたが次にルリグからダメージを受ける場合、代わりに【ルリグバリア】１つを消費し、そのダメージを受けない）
local s,id=GetID()
function s.n(tp) return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.n(tp)>0 end)
  -- [の間] 2체 이상일 때 1체당 《W》 하나씩 줄인다(없는 기호는 그대로)
  aux.SetCostBy(e1,function(e,tp,base)
    local n=s.n(tp)
    if n<2 then return base end
    for _=1,n do base=base:gsub("{W}","",1) end
    return base
  end)
  e1:SetOperation(function(e,tp)
    Duel.GainBarrier(tp,1,2)
  end)
  c:RegisterEffect(e1)
end
