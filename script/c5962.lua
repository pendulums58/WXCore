-- WXDi-P16-006 深緑クッキング
-- 【使用条件】あなたの場に緑のルリグがいる
-- あなたの場に緑のルリグが２体以上いるかぎり、このピースの使用コストはあなたの場にいる緑のルリグ１体につき《緑×1》減る。
-- あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.n(tp) return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_GREEN) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.n(tp)>0 end)
  -- [の間] 2체 이상일 때 1체당 《G》 하나씩 줄인다(없는 기호는 그대로)
  aux.SetCostBy(e1,function(e,tp,base)
    local n=s.n(tp)
    if n<2 then return base end
    for _=1,n do base=base:gsub("{G}","",1) end
    return base
  end)
  e1:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()>0 then Duel.SendToLife(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
