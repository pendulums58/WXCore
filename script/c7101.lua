-- WXK11-030 コードＶＬ　早瀬走
-- 【自】：このシグニがアタックしたとき、対戦相手のレベル３以下のシグニ１体を対象とし、このシグニをバニッシュしてもよい。そうした場合、それを手札に戻す。
-- 【出】：このシグニがシグニの効果によって場に出た場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- 이 시그니가 떠나면 배틀·데미지는 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=3 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local h=e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e) and h:IsLocation(LOCATION_SZONE) and Duel.SelectYesNo(tp)) then return end
    if Duel.Banish(h)>0 then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(function(e,tp,eg,ep,ev,re) return re~=nil and re:GetHandler():IsSigni() end)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
end
