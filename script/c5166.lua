-- WXDi-P04-058 紅魔　モラクス
-- 【自】：このシグニがアタックしたとき、このターンにあなたの効果によって対戦相手のエナゾーンからカードが１枚以上トラッシュに置かれていた場合、【エナチャージ１】をする。
-- ライフバースト：対戦相手のシグニ１体を対象とし、対戦相手が《無》《無》を支払わないかぎり、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 에나 코스트 지불은 효과가 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp) if Duel.GetEnaTrashedByOpp(1-tp)>0 then Duel.EnaCharge(tp,1) end end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.CanPayEna(1-tp,"{C}{C}") and Duel.SelectYesNo(1-tp) and Duel.PayEna(1-tp,"{C}{C}") then return end
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e2)
end
