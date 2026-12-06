-- WX24-P2-045 ピルルク/A-C
-- 【出】：対戦相手のルリグ１体と対戦相手のシグニ１体を対象とし、それらをダウンする。
-- 【出】手札を３枚捨てる：対戦相手のルリグ１体と対戦相手のシグニ１体を対象とし、それらを凍結する。
-- （凍結されたルリグとシグニは次の自分のアップフェイズにアップしない）
local s,id=GetID()
function s.initial_effect(c)
  -- 시그니가 없어도 루리그는 대상으로(FAQ 1)
  for i=0,1 do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i))
    e1:SetCode(EVENT_ON_PLAY)
    if i==1 then e1:SetCost(aux.DiscardCost(3)) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    end)
    e1:SetOperation(function(e)
      for x in Duel.GetTargets():Iter() do
        if x:IsRelateToEffect(e) then if i==0 then Duel.Down(x) else Duel.Freeze(x) end end
      end
    end)
    c:RegisterEffect(e1)
  end
end
