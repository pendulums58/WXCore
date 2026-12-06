-- WX24-P4-078 翠美　フレスコ
-- 【常】《相手ターン》：このシグニのパワーは＋2000される。
-- 【常】《相手ターン》：【シャドウ（パワー5000以下のシグニ）】（このシグニは対戦相手のパワー5000以下のシグニによって対象にされない）
local s,id=GetID()
function s.initial_effect(c)
  local function opp(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(opp)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- [の間] 【常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(opp)
  e2:SetValue(function(e,x) return x:IsSigni() and x:GetPower()<=5000 end)
  c:RegisterEffect(e2)
end
