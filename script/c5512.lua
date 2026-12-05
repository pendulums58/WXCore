-- WXDi-P09-TK01A コードイート　ケチャチャ (クラフト)
-- （このクラフトは効果以外によっては場に出せない）
-- 『【常】：これにアクセされているシグニのパワーを＋10000する。』
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_ACCE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetAcceHost() end)
  e1:SetValue(10000)
  c:RegisterEffect(e1)
end
