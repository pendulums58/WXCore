-- WX24-P4-062 羅石　シンシャ
-- 【出】手札から赤のカードを１枚捨てる：【エナチャージ１】
-- ライフバースト：対戦相手のパワー10000以下のシグニ１体を対象とし、対戦相手が《無》《無》《無》を支払わないかぎり、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(1,function(x) return x:IsColor(COLOR_RED) end))
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(10000))
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(1-tp,"{C}{C}{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}{C}{C}") then return end
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e2)
end
