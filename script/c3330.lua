-- WX24-D5-05 ダーク・ウィップ
-- このターン、あなたの効果によって対戦相手のシグニのパワーが－（マイナス）される場合、代わりに２倍－（マイナス）される。
-- このターン、対戦相手のシグニ１体のパワーが０以下になったとき、対戦相手のデッキの上からカードを２枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [の間] 「このターン」 나중에 나온 시그니도(FAQ 1)
    local d=Effect.CreateEffect(h)
    d:SetType(EFFECT_TYPE_FIELD)
    d:SetCode(EFFECT_DOUBLE_MINUS)
    d:SetValue(1)  -- 시그니가 아닌 내 효과도
    d:SetTargetRange(1,0)
    d:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(d,tp)
    -- [の間] 「このターン」 파워가 0 이하가 될 때마다
    local t=Effect.CreateEffect(h)
    t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Ability(id,0))
    t:SetCode(EVENT_POWER_ZERO)
    t:SetCondition(function(e2,tp2,eg,ep) return ep~=tp2 end)
    t:SetOperation(function(e2,tp2) Duel.SendToTrash(Duel.GetDecktopGroup(1-tp2,2),REASON_EFFECT) end)
    t:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(t,tp)
  end)
  c:RegisterEffect(e1)
end
