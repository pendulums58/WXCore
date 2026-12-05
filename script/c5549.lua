-- WXDi-P10-051 プリパラアイドル　ガァルル
-- 【起】《ダウン》：対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ダウン》：対戦相手のパワー3000以下のシグニ１体を対象とし、それをバニッシュする。この能力はあなたの場に他の＜プリパラ＞のシグニがある場合にしか使用できない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(aux.BanishPowerTarget(2000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 다른 ガァルル도 「他の＜プリパラ＞」(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp)
    local h=e:GetHandler()
    return Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_PRIPARA) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e2:SetCost(aux.SelfDownCost)
  e2:SetTarget(aux.BanishPowerTarget(3000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
