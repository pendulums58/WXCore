-- WX25-P2-074 幻蟲　アカシジミ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜凶蟲＞のシグニがある場合、対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_KYOUCHU),tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0 end)
  e1:SetTarget(aux.BanishPowerTarget(2000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
