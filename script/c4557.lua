-- WXDi-CP02-006 クロノス報道部
-- カードを２枚引き、手札を２枚捨てる。その後、好きな生徒１人との絆を獲得する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    aux.Discard(tp,2)
    aux.GainBond(tp)
  end)
  c:RegisterEffect(e1)
end
