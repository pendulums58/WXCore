-- WX24-P3-031 フォーチュン・エンヴィジョン
-- 対戦相手のパワー8000以下のシグニ１体を対象とし、それを手札に戻す。あなたのデッキの上からカードを５枚見る。その中から＜宇宙＞のシグニを２枚まで公開し手札に加え、好きな枚数のカードを好きな順番でデッキの一番下に置き、残りを好きな順番でデッキの一番上に戻す。
local s,id=GetID()
function s.initial_effect(c)
  -- 시그니가 없어도 뒷부분은 한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_UCHU),nil),0,2)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    local bottom=Duel.SelectCards(tp,rest,0,rest:GetCount())
    if bottom:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,bottom),false) end
    local top=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and not bottom:IsContains(x) end,nil)
    if top:GetCount()>0 then aux.ToDeckTopInOrder(tp,top) end
  end)
  c:RegisterEffect(e1)
end
