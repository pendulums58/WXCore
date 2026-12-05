-- WXDi-P10-059 蒼将　サイトウ
-- 【常】：対戦相手の場に凍結状態のシグニがあるかぎり、このシグニのパワーは＋4000される。
-- 【自】：このシグニがバトルによって凍結状態のシグニ１体をバニッシュしたとき、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsFrozen() end,e:GetHandlerPlayer(),0,LOCATION_SZONE,nil):GetCount()>0
  end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and x and x:IsPreviousFrozen()
  end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
end
