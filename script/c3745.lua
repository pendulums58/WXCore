-- WX25-CP1-034 ふたりの還る場所
-- 好きな生徒１人との絆を獲得する。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 카드명 하나를 선언한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    aux.GainBond(tp)
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
