-- WX24-P1-025 欣喜雀躍
-- あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルする。あなたのデッキの上からカードを３枚見る。その中からカードを好きな枚数手札に加え、残りをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil),tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g,0,3)
    if a:GetCount()>0 then Duel.SendToHand(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToEna(rest) end
  end)
  c:RegisterEffect(e1)
end
