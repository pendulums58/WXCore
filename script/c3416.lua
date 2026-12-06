-- WX24-P1-081 幻獣　マレーバク
-- 【自】：このシグニがアタックしたとき、このシグニのパワーが5000以上の場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－2000する。このシグニのパワーが10000以上の場合、代わりにターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e) return e:GetHandler():GetPower()>=5000 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    aux.AddPower(e,tc,e:GetHandler():GetPower()>=10000 and -5000 or -2000)
  end)
  c:RegisterEffect(e1)
end
