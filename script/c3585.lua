-- WX24-P4-003 エモーショナル・コンフリクト
-- 対戦相手のシグニ１体を対象とし、それを手札に戻す。あなたのトラッシュからそれと同じパワーのシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 장에서 대상으로 했을 때의 지금 파워(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local a=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if a then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()==a:GetPower() end,tp,LOCATION_TRASH,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets()
    local a=g:Filter(function(x) return x:IsLocation(LOCATION_SIGNI) end,nil):GetFirst()
    local b=g:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:GetControler()==tp end,nil):GetFirst()
    if a and a:IsRelateToEffect(e) then Duel.SendToHand(a) end
    if b and b:IsRelateToEffect(e) then Duel.SendToHand(b) end
  end)
  c:RegisterEffect(e1)
end
