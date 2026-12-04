-- WXDi-P06-068 DISCOVERY
-- あなたのデッキの上からカードを５枚見る。その中から《幻水姫　エルドラ//メモリア》を１枚まで公開し手札に加え、カード１枚をデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 1장은 반드시 덱 위에. 위·아래에 둘 때 공개하지 않는다(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local got,rest=aux.ExcavateToHand(tp,5,function(x) return x:IsCardName(5288) end,0,1,true)
    if rest:GetCount()==0 then return end
    local top=Duel.SelectCards(tp,rest,1,1):GetFirst()
    rest=rest:Filter(function(x) return x~=top end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Filter(function(y) return y:IsRelateToEffect(e) end,nil):Iter() do Duel.Down(x) end
  end)
  c:RegisterEffect(e2)
end
