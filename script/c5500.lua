-- WXDi-P09-067 コードライド　サザナミ
-- 【自】：このシグニがライズされたとき、対戦相手の手札を見る。
-- 【起】《ダウン》：カードを２枚引き、手札を２枚捨てる。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_RISEN)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.ConfirmCards(tp,h) end
  end)
  c:RegisterEffect(e1)
  -- 위에 라이즈한 시그니는 업 상태(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    aux.Discard(tp,2)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),0,1):GetFirst()
    if x then
      Duel.RevealCards(Group.CreateGroup(x))
      if Duel.SelectOption(tp,x,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
    end
    local r=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if r:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,r),false) end
  end)
  c:RegisterEffect(e3)
end
