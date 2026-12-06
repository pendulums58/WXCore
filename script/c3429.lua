-- WX24-P2-006 アズール・ウィッシュ
-- このアーツを使用する際、あなたのルリグデッキから青のアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《青×3》減る。
-- レベルの合計が５以下になるように対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
local function wish(e1,col,sym)
  local art=nil
  local function arts(e,tp) local h=e:GetHandler() return Duel.GetMatchingGroup(function(x) return x~=h and x:IsType(TYPE_ARTS) and x:IsColor(col) end,tp,LOCATION_LDECK,0,nil) end
  e1:SetMinCost(function(e,tp,base) return arts(e,tp):GetCount()>0 and Duel.ReduceCost(base,sym,1) or base end)
  return function(e,tp)
    art=nil
    local base,g=Duel.GetUseCost(),arts(e,tp)
    if g:GetCount()>0 and (not Duel.CanPayEna(tp,base) or Duel.SelectYesNo(tp)) then
      art=Duel.SelectCards(tp,g,1,1):GetFirst()
      Duel.SetUseCost(Duel.ReduceCost(base,sym,1))
    end
  end, function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if art then Duel.SendToLrigTrash(art,REASON_COST) end
  end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  local declare,cost=wish(e1,COLOR_BLUE,"{U}{U}{U}")
  e1:SetDeclare(declare)
  e1:SetCost(cost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetSelectCheck(function(g)
      local sum=0
      for x in g:Iter() do sum=sum+x:GetLevel() end
      return sum<=5
    end)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  e1:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(e1)
end
