-- WX25-P2-033 コード・ピルルク・φ2
-- 【グロウ】青かつ黒のルリグ（このカードは青と黒の２色を持つルリグからしかグロウできない）
-- 【常】：このルリグは青かつ黒のルリグにしかグロウできない。（青と黒の２色を持つルリグしか上に重ねられない）
local s,id=GetID()
local function blue_black(x) return x and x:IsColor(COLOR_BLUE) and x:IsColor(COLOR_BLACK) end
function s.initial_effect(c)
  -- 【グロウ】 조건: 지금 센터 루리그가 青かつ黒
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_GROW_PROC)
  e0:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return blue_black(Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()) end
  end)
  c:RegisterEffect(e0)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EFFECT_GROW_ONLY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTarget(function(e,x) return blue_black(x) end)
  c:RegisterEffect(e1)
end
