-- WX25-CP1-027 ハッキング
-- あなたのデッキの上からカードを５枚見る。その中から＜ブルアカ＞のカードを２枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。その後、この方法で青の＜ブルアカ＞のカードを１枚以上手札に加えた場合、対戦相手のパワー12000以下のシグニ１体を対象とし、対戦相手が手札を２枚捨てないかぎり、それをバニッシュする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local sg,rest=aux.ExcavateToHand(tp,5,ba,0,2,true)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if sg:Filter(function(x) return x:IsColor(COLOR_BLUE) end,nil):GetCount()==0 then return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if not tc then return end
    if Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil):GetCount()>=2 and Duel.SelectYesNo(1-tp)
      and Duel.SendToTrash(Duel.SelectDiscard(1-tp,2,2),REASON_EFFECT+REASON_DISCARD)==2 then return end
    if tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
