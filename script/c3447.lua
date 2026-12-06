-- WX24-P2-031 カオス・クラウン
-- 対戦相手のパワー10000以下のシグニ１体を対象とし、それを手札に戻す。あなたのデッキの上からカードを７枚見る。その中から＜天使＞と＜悪魔＞のシグニをそれぞれ１枚まで公開し手札に加え、残りをシャッフルしてデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 시그니가 없어도 뒷부분은 한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
    local g=Duel.GetDecktopGroup(tp,7)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Group.CreateGroup()
    for _,race in ipairs{RACE_TENSHI,RACE_AKUMA} do
      a:Merge(Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:IsClass(0,race) and not a:IsContains(x) end,nil),0,1))
    end
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest,true) end
  end)
  c:RegisterEffect(e1)
end
