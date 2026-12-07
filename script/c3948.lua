-- WX25-P1-091 コードアンチ　クサビモジ
-- 【出】手札から＜古代兵器＞のシグニを１枚捨てる：あなたのデッキの上からカードを３枚見る。その中からカードを１枚までエナゾーンに置き、カードを１枚までトラッシュに置き、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(1,aux.ClassFilter(0,RACE_KODAIHEIKI)))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g,0,1)
    if a:GetCount()>0 then Duel.SendToEna(a) end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    local t=Duel.SelectCards(tp,rest,0,1)
    if t:GetCount()>0 then Duel.SendToTrash(t,REASON_EFFECT) end
    rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
