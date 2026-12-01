-- WXDi-P02-066 幻水　チンアナゴ
-- 【常】：あなたの手札が４枚以上あるかぎり、このシグニのパワーは＋4000される。
-- ライフバースト：あなたの手札が４枚以上ある場合、対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local hand=function(p) return Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=4 end
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return hand(e:GetHandlerPlayer()) end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if hand(tp) then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
