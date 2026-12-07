-- WX25-P3-053 グズ子～シールド～
-- 【出】：このターン、次とその次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。
-- 【出】手札を３枚捨てる：このターン、次にあなたがダメージを受ける場合、代わりにあなたのデッキの上からカードを３枚トラッシュに置く。
-- （デッキが２枚以下の場合は置き換えられない）
local s,id=GetID()
-- [の間] 「このターン、次に」 덱 3장 트래시(한 번에 하나씩 쓴다. 둘 다면 3번, FAQ 2)
local function mill3(e,tp,n)
  for i=1,n do
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    e1:SetTargetRange(1,0)
    e1:SetLabel(3)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) mill3(e,tp,2) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(aux.DiscardCost(3))
  e2:SetOperation(function(e,tp) mill3(e,tp,1) end)
  c:RegisterEffect(e2)
end
