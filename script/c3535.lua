-- WX24-P3-042 マルチ・チャージング
-- 【エナチャージ３】をする。このターン、あなたのエナゾーンにあるカードは【マルチエナ】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,3)
    -- [の間] 「このターン」: 나중에 에나에 놓인 카드도(FAQ 1)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MULTI_ENA)
    e1:SetTargetRange(LOCATION_ENA,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
