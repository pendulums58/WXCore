-- WX19-047 大盾　ランタン
-- 【常】：対戦相手の効果によって、あなたのエナゾーンにあるカードはトラッシュに移動しない。
-- 【常】：対戦相手の効果によって、あなたの手札はトラッシュに移動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 둘: 상대 효과로 에나·패의 카드가 트래시로 가지 않는다
  for i,loc in ipairs{LOCATION_ENA,LOCATION_HAND} do
    local e0=aux.NoMoveByOpp(c,aux.Ability(id,i-1),loc,LOCATION_TRASH)
    e0:SetRange(LOCATION_SZONE)
    c:RegisterEffect(e0)
  end
end
