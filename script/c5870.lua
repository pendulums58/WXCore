-- WXDi-P15-005 俯瞰者からの啓示
-- あなたのデッキの上からカードを５枚見る。その中からあなたの場にいるルリグ１体につきそのルリグと共通する色を持つカードをそれぞれ１枚まで公開し、残りを好きな順番でデッキの一番下に置く。この方法で公開したカードを好きな枚数手札に加え、残りをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 루리그마다 그 루리그와 색을 함께 가진 카드 1장까지(모두 하양이면 하양 3장도, FAQ 1). 무색 카드는 고를 수 없다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local open=Group.CreateGroup()
    for l in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do
      local col=l:GetColor()
      local x=Duel.SelectCards(tp,g:Filter(function(y) return not open:IsContains(y) and y:GetColor()&col~=0 end,nil),0,1):GetFirst()
      if x then open:AddCard(x) end
    end
    local rest=g:Filter(function(y) return not open:IsContains(y) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    if open:GetCount()==0 then return end
    Duel.RevealCards(open)
    local h=Duel.SelectCards(tp,open,0,open:GetCount())
    if h:GetCount()>0 then Duel.SendToHand(h) end
    local en=open:Filter(function(y) return not h:IsContains(y) end,nil)
    if en:GetCount()>0 then Duel.SendToEna(en,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
