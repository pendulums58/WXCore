-- WX24-P4-037 スノー・チャージング
-- あなたのデッキの上からカードを１０枚見る。その中からカードを２枚まで選び、残りをデッキに加えてシャッフルする。この方法で選んだカードを好きな枚数手札に加え、残りをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 패에 넣는 카드는 공개하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,10)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g,0,2)
    aux.ShuffleDeck(tp)
    if a:GetCount()==0 then return end
    local h=Duel.SelectCards(tp,a,0,a:GetCount())
    if h:GetCount()>0 then Duel.SendToHand(h) end
    local rest=a:Filter(function(x) return not h:IsContains(x) end,nil)
    if rest:GetCount()>0 then Duel.SendToEna(rest) end
  end)
  c:RegisterEffect(e1)
end
