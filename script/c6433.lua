-- WXK03-059 コードライド　レーサーバイク
-- 【常】：あなたは【ライド】を《メインフェイズアイコン》と《アタックフェイズアイコン》を持つかのように使用できる。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 【ライド】를 어택 페이즈에도 쓸 수 있다(【ライド】가 없는 루리그에게 주지는 않는다, FAQ 1)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_RIDE_TIMING)
  e0:SetRange(LOCATION_SZONE)
  e0:SetTargetRange(1,0)
  c:RegisterEffect(e0)
end
