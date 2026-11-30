-- WXDi-P00-005 祝福の鍵の音 (ピース)
-- カードを３枚引き、手札を２枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 덱이 2장 이하면 그만큼 뽑고 2장 버린 뒤 리프레시(FAQ 2)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    aux.Discard(tp,2)
  end)
  c:RegisterEffect(e1)
end
