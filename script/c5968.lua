-- WXDi-P16-012 収斂せし扉　アト＝トレ
-- 【出】：あなたの手札からカードを３枚までエナゾーンに置く。
-- 【起】《ターン１回》《緑×0》：以下の２つから１つを選ぶ。
-- ①あなたの手札が０枚の場合、カードを２枚引く。
-- ②あなたのエナゾーンにカードがない場合、【エナチャージ２】をする。
-- 【起】《ゲーム１回》エナゾーンにあるすべてのカードをトラッシュに置き、手札をすべて捨てる：この方法でカードを合計５枚以上トラッシュに置いた場合、あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 then return end
    local x=Duel.SelectCards(tp,g,0,math.min(3,g:GetCount()))
    if x:GetCount()>0 then Duel.SendToEna(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 then Duel.Draw(tp,2) end
    elseif Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()==0 then Duel.EnaCharge(tp,2) end
  end)
  c:RegisterEffect(e2)
  -- 한쪽이 0장이어도 합계 5장 이상이면(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil),REASON_COST)
    n=n+Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),REASON_COST+REASON_DISCARD)
    e:SetLabel(n)
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()<5 then return end
    aux.ShuffleDeck(tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()>0 then Duel.SendToLife(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
