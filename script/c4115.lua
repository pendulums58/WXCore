-- WX25-P3-046 ツイステッド・ソード
-- このアーツの使用コストはあなたの場にある黒のシグニ１体につき《黒×1》減る。
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－20000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.SetCostBy(e1,function(e,tp,base)
    local n=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_SIGNI,0,nil):GetCount()
    return n>0 and Duel.ReduceCost(base,"{B}",n) or base
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-20000) end end)
  c:RegisterEffect(e1)
end
