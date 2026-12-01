-- WXDi-P03-052 コードアンチ　エレナ
-- 【常】：すべてのプレイヤーは白ではないスペルを使用できない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_CANNOT_USE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(1,1)
  e1:SetTarget(function(e,x) return x:IsType(TYPE_SPELL) and not x:IsColor(COLOR_WHITE) end)
  c:RegisterEffect(e1)
end
