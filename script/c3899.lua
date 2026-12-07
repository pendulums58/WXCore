-- WX25-P1-041 音吐朗朗
-- 対戦相手のパワー8000以下のシグニ１体を対象とし、それをエナゾーンに置く。あなたのデッキの上からカードを４枚見る。その中から緑のシグニ１枚と、そのシグニと共通するクラスを持たないシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=8000 end,tp,0,LOCATION_SIGNI,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,nil),0,1):GetFirst()
    local pick=Group.CreateGroup()
    if a then
      pick:AddCard(a)
      local b=Duel.SelectCards(tp,g:Filter(function(x) return x~=a and x:IsSigni() and aux.NoCommonClass(Group.CreateGroup(a,x)) end,nil),0,1):GetFirst()
      if b then pick:AddCard(b) end
    end
    if pick:GetCount()>0 then Duel.RevealCards(pick) Duel.SendToHand(pick) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
