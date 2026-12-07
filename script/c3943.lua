-- WX25-P1-086 羅原　Nb
-- 【自】《相手ターン》《ターン１回》：あなたのシグニ１体がバニッシュされたとき、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local o1=Effect.CreateEffect(c)
  o1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  o1:SetDescription(aux.Ability(id,0))
  o1:SetCode(EVENT_BANISHED)
  o1:SetRange(LOCATION_SIGNI)
  o1:SetCountLimit(1)
  o1:SetCondition(function(e,tp,eg) return Duel.GetTurnPlayer()~=tp and eg:Filter(function(x) return x:GetPreviousControler()==tp and x:IsType(TYPE_SIGNI) end,nil):GetCount()>0 end)
  o1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(o1)
end
