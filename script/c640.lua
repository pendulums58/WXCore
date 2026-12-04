-- WXDi-P04-064 羅原　Ga
-- ライフバースト：カードを２枚引く。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e1)
end
