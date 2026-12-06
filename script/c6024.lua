-- WXDi-P16-086 コードアート　L・マイク
-- 【チーム】＜Card Jockey＞
-- 【チーム出】手札を１枚捨てる：あなたのデッキの上からカードを４枚見る。その中からカードを１枚まで手札に加えるかエナゾーンに置き、好きな枚数のカードを好きな順番でデッキの一番下に置き、残りを好きな順番でデッキの一番上に戻す。
-- 【常】：あなたの場に＜Card Jockey＞のルリグが３体いないかぎり、このカードはすべての領域で色を失う。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,"Card Jockey") end)
  e1:SetCost(aux.DiscardCost(1))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g,0,1):GetFirst()
    if x then
      if Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_ENA)==0 then Duel.SendToHand(x) else Duel.SendToEna(x,REASON_EFFECT) end
    end
    local left=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    local bot=Duel.SelectCards(tp,left,0,left:GetCount())
    if bot:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,bot),false) end
    local top=left:Filter(function(y) return not bot:IsContains(y) end,nil)
    if top:GetCount()>1 then aux.ToDeckTopInOrder(tp,top) end
  end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 모든 영역에서(덱·패·트래시·에나에서도)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EFFECT_CHANGE_COLOR)
  e2:SetRange(LOCATION_SZONE+aux.LOCATION_NONFIELD)
  e2:SetCondition(function(e) return not Duel.IsTeam(e:GetHandlerPlayer(),"Card Jockey") end)
  e2:SetValue(0)
  c:RegisterEffect(e2)
end
