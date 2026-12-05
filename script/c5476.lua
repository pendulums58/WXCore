-- WXDi-P09-033 あーやの踊りについてきてね！
-- 【出】：カードを１枚引く。
-- 【出】：《コインアイコン》《コインアイコン》を得る。
-- （プレイヤーが保持できる《コインアイコン》の上限は５枚である）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  -- 4장이면 1장만 얻어 5장(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) Duel.AddCoin(tp,2) end)
  c:RegisterEffect(e2)
end
