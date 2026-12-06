-- WX24-P4-034 カース・ストリング
-- あなたのデッキの上からカードを５枚トラッシュに置く。その後、この方法でトラッシュに置かれたカードの中からシグニを２枚まで対象とし、それらを手札に加える。この方法で手札に加えたカード１枚が黒で、もう１枚が白か赤か青か緑の場合、対戦相手のデッキの上からカードを８枚トラッシュに置く。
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
    local g=Duel.GetDecktopGroup(tp,5)
    Duel.SendToTrash(g,REASON_EFFECT)
    local cand=g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:IsSigni() end,nil)
    local a=Duel.SelectTarget(tp,function(x) return cand:IsContains(x) end,tp,LOCATION_TRASH,0,0,2,nil)
    if a:GetCount()==0 then return end
    Duel.SendToHand(a)
    if pair(a:Filter(function(x) return x:IsLocation(LOCATION_HAND) end,nil),COLOR_BLACK) then
      Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,8),REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
end
