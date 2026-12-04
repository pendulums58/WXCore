-- WXDi-P05-044 聖将　トキユキ
-- 【常】《相手ターン》：あなたのセンタールリグが白であるかぎり、このシグニのパワーは＋5000される。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local p=e:GetHandlerPlayer()
    local lc=Duel.GetMatchingGroup(nil,p,LOCATION_LRIG,0,nil):GetFirst()
    return Duel.GetTurnPlayer()~=p and lc and lc:IsColor(COLOR_WHITE)
  end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
end
