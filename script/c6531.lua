-- WXK04-075 紅蓮の使い魔　キマ
-- 【起】《ダウン》：このターン、次にあなたが【出】能力を発動する場合、それの発動コストは《赤×1》減る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(aux.SelfDownCost)
  e1:SetOperation(function(e,tp,eg)
    -- [まで] 「このターン、次に」
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_ON_PLAY_COST_DOWN)
    e2:SetTargetRange(1,0)
    e2:SetEnaCost("{R}")
    e2:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
end
