-- WXDi-D04-013 聖天　ミカエル
-- 【常】：このシグニが左か右のシグニゾーンにあるかぎり、あなたの中央のシグニゾーンにあるシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetCondition(function(e) local h=e:GetHandler() return h:IsInZone("signi_left") or h:IsInZone("signi_right") end)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsInZone("signi_center") end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
end
