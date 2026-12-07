-- WX25-P3-097 幻竜　テノント
-- 【出】：あなたのエナゾーンにあるカードが３枚以下の場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) if Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()<=3 then Duel.EnaCharge(tp,1) end end)
  c:RegisterEffect(e1)
end
