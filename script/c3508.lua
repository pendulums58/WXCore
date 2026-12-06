-- WX24-P3-006 タイム・ダイバー・ダウン
-- このアーツを使用する際、手札から青のカードを３枚まで捨てる。このアーツの使用コストはこの方法で捨てたカード１枚につき《青×1》減る。
-- 《リコレクトアイコン》［４枚以上］対戦相手のすべてのシグニをダウンする。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function blues(tp) return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLUE) end,tp,LOCATION_HAND,0,nil) end
function s.initial_effect(c)
  local sel=nil
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetMinCost(function(e,tp,base) return Duel.ReduceCost(base,"{U}",math.min(3,blues(tp):GetCount())) end)
  e1:SetDeclare(function(e,tp)
    local base,g=Duel.GetUseCost(),blues(tp)
    local hi=math.min(3,g:GetCount())
    local lo=0
    while lo<hi and not Duel.CanPayEna(tp,Duel.ReduceCost(base,"{U}",lo)) do lo=lo+1 end
    sel=Duel.SelectCards(tp,g,lo,hi)
    Duel.SetUseCost(Duel.ReduceCost(base,"{U}",sel:GetCount()))
  end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if sel and sel:GetCount()>0 then Duel.SendToTrash(sel,REASON_COST+REASON_DISCARD) end
  end)
  e1:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do Duel.Down(x) end
  end)
  c:RegisterEffect(e1)
end
