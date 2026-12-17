-- WXK11-028 仁の遊　ベイゴマ
-- 【自】《ターン１回》：このシグニがアタックしたとき、あなたの他のシグニを２体まで対象とし、それらを手札に戻す。その後、あなたのデッキの上からカードをこの方法で手札に戻したシグニと同じ枚数公開し、その中から白のシグニ１枚を手札に加えるかダウン状態で場に出す。残りを好きな順番でデッキの一番上に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCountLimit(1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,0,2,e:GetHandler())
  end)
  e1:SetOperation(function(e,tp)
    local back=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    local n=back:GetCount()>0 and Duel.SendToHand(back) or 0
    if n==0 then return end
    local g=Duel.GetDecktopGroup(tp,n)
    if g:GetCount()==0 then return end
    Duel.RevealCards(g)
    -- 낼 존은 고른다(FAQ 1)
    local x=Duel.SelectCards(tp,g:Filter(function(y) return y:IsSigni() and y:IsColor(COLOR_WHITE) end,nil),0,1):GetFirst()
    if x and (Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 or not Duel.PutOnField(x,tp,false,true)) then Duel.SendToHand(x) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then aux.ToDeckTopInOrder(tp,rest) end
  end)
  c:RegisterEffect(e1)
end
