-- WXDi-P14-029 ママ♥ハッピー
-- 【出】：【エナチャージ１】
-- 【出】：《コインアイコン》《コインアイコン》を得る。
-- （プレイヤーが保持できる《コインアイコン》の上限は５枚である）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) Duel.AddCoin(tp,2) end)
  c:RegisterEffect(e2)
end
