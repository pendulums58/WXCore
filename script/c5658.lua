-- WXDi-P12-039 アイヤイ　ミラクルローリング
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からカード１枚と、そのカードと共通する色を持たないカードを１枚までエナゾーンに置き、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 첫 장이 무색이면 둘째는 아무 카드나(무색 2장도, FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local a=Duel.SelectCards(tp,g,1,1):GetFirst()
    local pick=Group.CreateGroup(a)
    local col=a:GetColor()
    local rest=g:Filter(function(x) return x~=a and x:GetColor()&col==0 end,nil)
    if rest:GetCount()>0 then pick:Merge(Duel.SelectCards(tp,rest,0,1)) end
    Duel.SendToEna(pick)
    local back=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if back:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,back),false) end
  end)
  c:RegisterEffect(e1)
end
