-- WXDi-P01-086 羅星　コルバス
-- ライフバースト：対戦相手は自分のシグニ１体を選びトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 아니라 【シャドウ】로 막지 못한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
