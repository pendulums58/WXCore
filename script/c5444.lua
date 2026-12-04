-- WXDi-P08-056 コードアート　Ｐテトフライヤー
-- 【常】：あなたのトラッシュにスペルがあるかぎり、このシグニのパワーは＋4000される。
-- 【出】スペルを１枚捨てる：対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_SPELL) end,e:GetHandlerPlayer(),LOCATION_TRASH,0,nil):GetCount()>0 end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(aux.DiscardCost(1,function(x) return x:IsType(TYPE_SPELL) end))
  e2:SetTarget(aux.BanishPowerTarget(2000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
