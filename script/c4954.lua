-- WXDi-P01-064 幻水　リュグツカ
-- 【出】：カードを１枚引き、手札を１枚捨てる。
-- ライフバースト：カードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 강제(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e2)
end
