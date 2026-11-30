-- WXK04-068 紅蓮の使い魔　ラー
-- 【常】：このシグニのパワーはあなたの場にある他の＜紅蓮＞のシグニ１体につき＋4000される。
-- 【常】：対戦相手のターンの間、このシグニがバニッシュされる場合、代わりにバニッシュされず、ターン終了時まで、この能力を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  -- [の間] 【常】
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e) local h=e:GetHandler() return 4000*Duel.GetMatchingGroup(function(x) return x~=h and (function(x) return x:IsSigni() and x:IsClass(0,RACE_GUREN) end)(x) end,h:GetControler(),LOCATION_SZONE,0,nil):GetCount() end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 対戦相手のターンの間、バニッシュされる場合、代わりにバニッシュされず、ターン終了時まで、この能力を失う
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_BANISH_REPLACE)
  e2:SetProperty(EFFECT_FLAG_REPLACE_FORCED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e2:SetOperation(function(e) Duel.LoseAbility(e,RESET_PHASE+PHASE_END) end)
  c:RegisterEffect(e2)
end
