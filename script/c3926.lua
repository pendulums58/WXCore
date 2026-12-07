-- WX25-P1-069 羅原　Ca
-- 【自】：このシグニがバニッシュされたとき、あなたのデッキの上からカードを３枚見る。その中から＜原子＞のシグニ１枚を公開し手札に加え、残りを好きな順番でデッキの一番下に置く。
-- 【自】：対戦相手のターン終了時、このシグニをバニッシュしてもよい。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local b1=Effect.CreateEffect(c)
  b1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  b1:SetDescription(aux.Ability(id,0))
  b1:SetCode(EVENT_BANISHED)
  b1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(aux.ClassFilter(0,RACE_GENSHI),nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(b1)
  local t2=Effect.CreateEffect(c)
  t2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  t2:SetDescription(aux.Ability(id,1))
  t2:SetCode(EVENT_TURN_END)
  t2:SetRange(LOCATION_SIGNI)
  t2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  t2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) and Duel.SelectYesNo(tp) then Duel.Banish(h) end
  end)
  c:RegisterEffect(t2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),1,1)
    local x=a:GetFirst()
    if x then
      Duel.RevealCards(a)
      if Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(lb)
end
