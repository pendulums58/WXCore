-- WX24-P4-028 火剛杖
-- 手札を２枚捨て、カードを４枚引く。その後、この方法で捨てたカード１枚が赤で、もう１枚が白か青か緑か黒の場合、対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。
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
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local d=Duel.SelectDiscard(tp,math.min(2,h:GetCount()),math.min(2,h:GetCount()))
    if d:GetCount()>0 then Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD) end
    Duel.Draw(tp,4)
    if not pair(d:Filter(function(x) return x:IsLocation(LOCATION_TRASH) end,nil),COLOR_RED) then return end
    local m=aux.BanishPowerLimit(e,10000)
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
