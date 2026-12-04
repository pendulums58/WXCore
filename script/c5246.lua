-- WXDi-P05-070 翠将　ウィリアムテル
-- 【自】：このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(s.BattleBanishCon)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
end
-- 「このシグニがバトルによって対戦相手のシグニ１体をバニッシュしたとき」(FIELD EVENT_BANISHED의 조건)
function s.BattleBanishCon(e,tp,eg,ep,ev,re,r)
  local x=eg:GetFirst()
  return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and x and x:GetOwner()~=tp
end
