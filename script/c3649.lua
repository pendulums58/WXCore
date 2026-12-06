-- WX24-P4-069 コードアート　Wオーターサーバー
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からスペルを１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。この方法でカードを手札に加えた場合、手札を１枚捨てる。
-- ライフバースト：カードを３枚引き、手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g:Filter(function(x) return x:IsType(TYPE_SPELL) end,nil),0,1)
    if a:GetCount()>0 then Duel.RevealCards(a) Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if a:Filter(function(x) return x:IsLocation(LOCATION_HAND) end,nil):GetCount()>0 then aux.Discard(tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e2)
end
