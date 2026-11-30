-- WXDi-P00-016 ウムル＝フリーズ
-- 【出】：対戦相手のシグニを２体まで対象とし、それらを凍結する。対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  -- 시그니가 없어도 버리게 한다(FAQ 1)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.Freeze(x) end
    end
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e1)
end
