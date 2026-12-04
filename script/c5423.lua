-- WXDi-P08-028 リル・炎舞
-- 【出】：対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】：《コインアイコン》《コインアイコン》を得る。
-- （プレイヤーが保持できる《コインアイコン》の上限は５枚である）
local s,id=GetID()
function s.initial_effect(c)
  -- 강제(FAQ 1). 상한 5(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) Duel.AddCoin(tp,2) end)
  c:RegisterEffect(e2)
end
