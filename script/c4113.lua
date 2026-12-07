-- WX25-P3-044 神工鬼斧
-- このアーツの使用コストはあなたの場にある緑のシグニ１体につき《緑×1》減る。
-- 対戦相手のパワー5000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  aux.SetCostBy(e1,function(e,tp,base)
    local n=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SIGNI,0,nil):GetCount()
    return n>0 and Duel.ReduceCost(base,"{G}",n) or base
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=5000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
