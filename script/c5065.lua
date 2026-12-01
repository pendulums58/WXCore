-- WXDi-P03-019 DJ.LOVIT-RE-EDIT
-- 【出】すべてのシグニを場からトラッシュに置き、手札とエナゾーンにあるすべてのカードをトラッシュに置く：対戦相手のすべてのシグニをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 코스트는 자기 카드만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local sg=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil)
    if sg:GetCount()>0 then Duel.SendToTrash(sg,REASON_COST) end
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 then Duel.SendToTrash(hg,REASON_COST+REASON_DISCARD) end
    local eg2=Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil)
    if eg2:GetCount()>0 then Duel.SendToTrash(eg2,REASON_COST) end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.Banish(g) end
  end)
  c:RegisterEffect(e1)
end
