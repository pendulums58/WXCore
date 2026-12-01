-- WXDi-P03-069 幻水　トビエイ
-- ライフバースト：対戦相手は自分のシグニ１体を選びデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상을 고르지 않아 【シャドウ】도 고를 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectCards(1-tp,g,1,1),false) end
  end)
  c:RegisterEffect(e1)
end
