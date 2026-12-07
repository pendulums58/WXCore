-- WX25-P2-032 コード・ピルルク・π2
-- 【常】：このルリグは青かつ黒のルリグにしかグロウできない。（青と黒の２色を持つルリグしか上に重ねられない）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GROW_ONLY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTarget(function(e,x) return x:IsColor(COLOR_BLUE) and x:IsColor(COLOR_BLACK) end)
  c:RegisterEffect(e1)
end
