-- WX24-P2-034 炎打一振
-- 対戦相手のセンタールリグと共通する色を持たない対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 무색은 색을 갖지 않아 무색끼리도 공통하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local col=aux.CenterColor(1-tp)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetColor()&col==0 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
