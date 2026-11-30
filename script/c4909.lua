-- WXDi-P01-008 きゅるり☆きゅるりら (ピース)
-- カードを１枚引き、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 덱이 1장이면 뽑고 끝, 그 뒤 리프레시(FAQ 2)
  e1:SetOperation(function(e,tp)
    if Duel.Draw(tp,1)==0 or Duel.GetMatchingGroup(nil,tp,LOCATION_MDECK,0,nil):GetCount()==0 then return end
    Duel.EnaCharge(tp,1)
  end)
  c:RegisterEffect(e1)
end
