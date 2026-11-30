-- WXDi-P00-053 中装　ホタルマル
-- 【常】：あなたのターンの間、このシグニの隣にあるあなたのシグニのパワーを＋３０００する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 隣 = 존 링크(중앙이 지워지면 왼쪽·오른쪽은 이웃이 아니다, FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetTarget(function(e,x) return e:GetHandler():IsAdjacent(x) end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
end
