-- WX25-P1-039 スター・フォーメーション
-- あなたのデッキの上からカードを５枚見る。その中から＜原子＞のシグニを１枚まで公開し手札に加え、＜原子＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。その後、この効果で場に出たシグニのレベル以下の対戦相手のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local genshi=g:Filter(aux.ClassFilter(0,RACE_GENSHI),nil)
    local a=Duel.SelectCards(tp,genshi,0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local b=Duel.SelectCards(tp,genshi:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
    local lv=nil
    if b and Duel.PutOnField(b,tp) and b:IsLocation(LOCATION_SIGNI) then lv=b:GetLevel() end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if not lv then return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=lv end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
