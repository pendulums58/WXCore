-- WX26-P1-TK01A コードイート　マヨネーズ
-- 【常】：これにアクセされているシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] これにアクセされているシグニのパワーを＋3000する
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_ACCE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetAcceHost() end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
end
