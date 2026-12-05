-- WXDi-P09-TK02A コードイート　セアブラマシマシ (クラフト)
-- （このクラフトは効果以外によっては場に出せない）
-- 『【常】：これにアクセされているシグニは【ランサー】を得る。』
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LANCER)
  e1:SetRange(LOCATION_ACCE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetAcceHost() end)
  c:RegisterEffect(e1)
end
