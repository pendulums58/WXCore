-- WX24-P4-004 自己顕火
-- カードを３枚引く。その後、対戦相手のシグニ１体を対象とし、それのレベル１につき手札を１枚捨ててもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 먼저 뽑고 대상(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if not tc then return end
    local n=tc:GetLevel()
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<n or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,n)==n then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
