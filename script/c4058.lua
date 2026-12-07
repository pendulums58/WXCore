-- WX25-P2-097 曲芸
-- 以下の２つから１つを選ぶ。
-- ①あなたのデッキの上からカードを３枚見る。その中から＜遊具＞のシグニ１枚をエナゾーンに置き、残りを好きな順番でデッキの一番下に置く。
-- ②あなたのエナゾーンから＜遊具＞のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
local yugu=aux.ClassFilter(0,RACE_YUGU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==1 then Duel.SelectTarget(tp,yugu,tp,LOCATION_ENA,0,1,1,nil) end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==1 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
      return
    end
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(yugu,nil),1,1)
    if a:GetCount()>0 then Duel.SendToEna(a,REASON_EFFECT) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local x=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if Duel.CanPutAll(Group.CreateGroup(x),tp) and Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then Duel.PutOnField(x,tp) else Duel.SendToHand(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
