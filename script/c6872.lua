-- WXK08-086 小書　アルベル
-- 【常】：このカードの上にある＜ウェポン＞のシグニのパワーを＋2000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_UNDER)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and x:IsSigni() and x:IsClass(0,RACE_WEAPON) end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
end
