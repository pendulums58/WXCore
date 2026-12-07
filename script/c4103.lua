-- WX25-P3-034 断罪　遊月・壱
-- 【常】：このルリグは赤かつ緑のルリグにしかグロウできない。（赤と緑の２色を持つルリグしか上に重ねられない）
local s,id=GetID()
local function red_green(x) return x and x:IsColor(COLOR_RED) and x:IsColor(COLOR_GREEN) end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GROW_ONLY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTarget(function(e,x) return red_green(x) end)
  c:RegisterEffect(e1)
end
