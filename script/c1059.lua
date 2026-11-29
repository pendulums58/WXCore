-- WX20-032 聖笏の威光　ハシュマル
-- 【常】：あなたのライフクロスは１ターンに１枚までしかクラッシュされない。
-- （複数枚のライフクロスがクラッシュされる場合は１枚だけクラッシュされる）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_CRUSH_LIMIT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,0)
  e1:SetValue(1)
  c:RegisterEffect(e1)
end
