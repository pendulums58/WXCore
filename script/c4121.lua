-- WX25-P3-052 ママ♥家庭教師
-- 【出】：あなたのデッキの上からカードを４枚見る。その中からシグニを２枚までエナゾーンに置き、残りを好きな順番でデッキの一番下に置く。その後、この効果でエナゾーンに置いたシグニのレベルの合計が４以下の場合、あなたのエナゾーンからカードを２枚まで対象とし、それらを手札に加える。レベルの合計が５以上の場合、カードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    local sum=0
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local a=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),0,2)
      if a:GetCount()>0 then
        Duel.SendToEna(a,REASON_EFFECT)
        for x in a:Iter() do if x:IsLocation(LOCATION_ENA) then sum=sum+x:GetLevel() end end
      end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    if sum>=5 then Duel.Draw(tp,2) return end
    local t=Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,2,nil)
    if t:GetCount()>0 then Duel.SendToHand(t,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
