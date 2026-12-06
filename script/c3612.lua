-- WX24-P4-030 グレア・アット
-- カードを４枚引き、手札を２枚捨てる。この方法で捨てたカード１枚が青で、もう１枚が白か赤か緑か黒の場合、対戦相手の手札を１枚見ないで選び、捨てさせる。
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
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,4)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local d=Duel.SelectDiscard(tp,math.min(2,h:GetCount()),math.min(2,h:GetCount()))
    if d:GetCount()>0 then Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD) end
    if not pair(d:Filter(function(x) return x:IsLocation(LOCATION_TRASH) end,nil),COLOR_BLUE) then return end
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil),1,1)
    if x:GetCount()>0 then Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
end
