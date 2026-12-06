-- WX24-P3-002 リメンバー・ミー
-- このアーツを使用する際、手札から《ガードアイコン》を持つシグニを好きな枚数捨てる。このアーツの使用コストはこの方法で捨てたカード１枚につき《白×2》減る。
-- 《リコレクトアイコン》［４枚以上］ターン終了時まで、対戦相手のすべてのシグニは「【常】：アタックできない。」を得る。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
local function guards(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_HAND,0,nil) end
function s.initial_effect(c)
  local sel=nil  -- 선언 때 고른 카드. 확정되면 버린다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetMinCost(function(e,tp,base) return Duel.ReduceCost(base,"{W}",2*guards(tp):GetCount()) end)
  e1:SetDeclare(function(e,tp)
    local base,g=Duel.GetUseCost(),guards(tp)
    -- 낼 수 있게 되는 최소 장수부터
    local lo=0
    while lo<g:GetCount() and not Duel.CanPayEna(tp,Duel.ReduceCost(base,"{W}",2*lo)) do lo=lo+1 end
    sel=Duel.SelectCards(tp,g,lo,g:GetCount())
    Duel.SetUseCost(Duel.ReduceCost(base,"{W}",2*sel:GetCount()))
  end)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if sel and sel:GetCount()>0 then Duel.SendToTrash(sel,REASON_COST+REASON_DISCARD) end
  end)
  e1:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SIGNI,nil):Iter() do aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end
  end)
  c:RegisterEffect(e1)
end
