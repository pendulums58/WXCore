-- WXDi-P03-051 コードアート　Ａムライト
-- ライフバースト：対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらは「【常】：アタックできない。」を得る。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 없어도 뽑는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e1)
end
