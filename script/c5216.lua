-- WXDi-P05-028 まほまほ☆ずががーん
-- 【出】：対戦相手のシグニ１体を対象とし、対戦相手が手札を２枚捨てないかぎり、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local p=1-tp
    if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=2 and Duel.SelectYesNo(p) and aux.Discard(p,2)==2 then return end
    aux.AddPower(e,tc,-12000)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
