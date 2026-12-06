-- WX24-P3-039 ブーケ・メイキング
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。あなたのデッキの上からカードを５枚見る。その中から＜悪魔＞のシグニを１枚まで公開し手札に加え、＜悪魔＞のシグニを１枚まで場に出し、残りを好きな順番でデッキの一番下に置く。この効果で場に出たシグニのレベル１につき対戦相手のデッキの上からカードを１枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-8000) end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local f=aux.ClassFilter(0,RACE_AKUMA)
    local a=Duel.SelectCards(tp,g:Filter(f,nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local b=Duel.SelectCards(tp,g:Filter(function(x) return f(x) and x:IsLocation(LOCATION_MDECK) end,nil),0,1):GetFirst()
    if b then Duel.PutOnField(b,tp) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if b and b:IsLocation(LOCATION_SIGNI) and b:GetLevel()>0 then Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,b:GetLevel()),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
