-- WXK11-064 ＴＨＲＥＥ　ＯＵＴＳＩＤＥ
-- あなたのデッキの上からカードを３枚公開する。その中から対戦相手の選んだカード１枚をトラッシュに置き、残りを手札に加える。
-- ライフバースト：カードを３枚引き、手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱이 1장이면 그것을 트래시에 두고 패에는 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.RevealCards(g)
    local x=Duel.SelectCards(1-tp,g,1,1):GetFirst()
    Duel.SendToTrash(x,REASON_EFFECT)
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToHand(rest) end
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
