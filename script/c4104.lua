-- WX25-P3-035 花咲乱　遊月・弐
-- 【グロウ】赤かつ緑のルリグ（このカードは赤と緑の２色を持つルリグからしかグロウできない）
-- 【常】：このルリグは赤かつ緑のルリグにしかグロウできない。（赤と緑の２色を持つルリグしか上に重ねられない）
local s,id=GetID()
local function red_green(x) return x and x:IsColor(COLOR_RED) and x:IsColor(COLOR_GREEN) end
function s.initial_effect(c)
  -- 【グロウ】 조건: 지금 센터 루리그가 赤かつ緑
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_GROW_PROC)
  e0:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return red_green(Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()) end
  end)
  c:RegisterEffect(e0)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_GROW_ONLY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTarget(function(e,x) return red_green(x) end)
  c:RegisterEffect(e1)
end
