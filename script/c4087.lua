-- WX25-P3-006 ハート・ザ・キッス
-- あなたの手札の枚数が対戦相手より２枚以上多いかぎり、このアーツの使用コストは《青×2》減る。
-- 対戦相手のルリグ１体と対戦相手のシグニ１体を対象とし、それらをダウンする。
local s,id=GetID()
local function hand(p) return Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount() end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.SetCostBy(e1,function(e,tp,base) if hand(tp)>=hand(1-tp)+2 then return Duel.ReduceCost(base,"{U}",2) end return base end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(e1)
end
