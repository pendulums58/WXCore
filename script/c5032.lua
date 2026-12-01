-- WXDi-P02-069 羅星　ドラド
-- ライフバースト：カードを２枚引く。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 뽑는 것은 발동한 플레이어, 버리는 것은 그 상대(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e1)
end
