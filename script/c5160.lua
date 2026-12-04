-- WXDi-P04-050 聖将　コウチュウ
-- 【常】：このシグニがアップ状態であるかぎり、このシグニのパワーは＋5000される。
-- 【常】：このシグニがアップ状態であるかぎり、このシグニの隣にあるあなたのシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return e:GetHandler():IsUp() end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  -- [の間] 【常】 隣 = 이웃 존(왼쪽이면 중앙만, FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTargetRange(LOCATION_SIGNI,0)
  e2:SetCondition(function(e) return e:GetHandler():IsUp() end)
  e2:SetTarget(function(e,x) return e:GetHandler():IsAdjacent(x) end)
  e2:SetValue(3000)
  c:RegisterEffect(e2)
end
