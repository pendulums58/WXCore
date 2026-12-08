-- WX26-P1-038 双腕爆機
-- 対戦相手のパワー10000以下のシグニ１体を対象とし、それをバニッシュする。あなたのデッキの上からカードを５枚見る。その中から＜乗機＞のシグニを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(aux.BanishPowerTarget(10000))
  e1:SetOperation(function(e,tp)
    aux.BanishOp(e,tp)
    local _,rest=aux.ExcavateToHand(tp,5,aux.ClassFilter(0,RACE_JOUKI),0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
