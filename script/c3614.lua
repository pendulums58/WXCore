-- WX24-P4-032 花枝招展
-- あなたのトラッシュから《ガードアイコン》を持たないカードを２枚まで対象とし、それらをエナゾーンに置く。この方法でエナゾーンに置いたカード１枚が緑で、もう１枚が白か赤か青か黒の場合、カードを２枚引く。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
-- 「１枚がcolで、もう１枚が他の色」: 여러 색이면 어느 쪽으로도 센다(FAQ 1)
local function pair(g,col)
  if g:GetCount()~=2 then return false end
  local a,b=g[1],g[2]
  local function other(x) for _,k in ipairs(COLORS) do if k~=col and x:IsColor(k) then return true end end return false end
  return (a:IsColor(col) and other(b)) or (b:IsColor(col) and other(a))
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 then return end
    Duel.SendToEna(g)
    if pair(g:Filter(function(x) return x:IsLocation(LOCATION_ENA) end,nil),COLOR_GREEN) then Duel.Draw(tp,2) end
  end)
  c:RegisterEffect(e1)
end
