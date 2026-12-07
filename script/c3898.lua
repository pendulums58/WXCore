-- WX25-P1-040 アッパー・アロー
-- 対戦相手のパワー12000以下のシグニ１体を対象とし、対戦相手が手札を３枚捨てないかぎり、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(1-tp) and aux.Discard(1-tp,3)==3 then return end
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e1)
end
