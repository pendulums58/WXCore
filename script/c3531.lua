-- WX24-P3-037 一筆啓上
-- 対戦相手のパワー8000以下のシグニ１体を対象とし、それをエナゾーンに置く。あなたのデッキの上からカードを５枚見る。その中から＜美巧＞のシグニを１枚まで公開し手札に加え、＜美巧＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。次の対戦相手のターン終了時まで、この効果で場に出たシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local f=aux.ClassFilter(0,RACE_BIKOU)
    local a=Duel.SelectCards(tp,g:Filter(f,nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local b=Duel.SelectCards(tp,g:Filter(function(x) return f(x) and x:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
    if b then Duel.PutOnField(b,tp) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if not (b and b:IsLocation(LOCATION_SIGNI)) then return end
    -- [まで] 次の対戦相手のターン終了時まで(메인 페이즈 → 엔드 2번)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(3000)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    b:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
end
