-- WXDi-P16-004 真紅の熱線
-- 【使用条件】あなたの場に赤のルリグがいる
-- あなたの場に赤のルリグが２体以上いるかぎり、このピースの使用コストはあなたの場にいる赤のルリグ１体につき《赤×1》減る。
-- 対戦相手のライフクロス１枚をトラッシュに置く。
local s,id=GetID()
function s.n(tp) return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_RED) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.n(tp)>0 end)
  -- [の間] 2체 이상일 때 1체당 《R》 하나씩 줄인다(없는 기호는 그대로)
  aux.SetCostBy(e1,function(e,tp,base)
    local n=s.n(tp)
    if n<2 then return base end
    for _=1,n do base=base:gsub("{R}","",1) end
    return base
  end)
  e1:SetOperation(function(e,tp)
    -- 라이프 버스트는 발동하지 않는다(FAQ 1)
    local g=Duel.GetLifetopGroup(1-tp,1)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
