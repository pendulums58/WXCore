-- WXDi-P02-064 蒼天　ヘケト
-- 【出】：あなたのデッキの上からカードを３枚見る。その中から好きな枚数のカードを好きな順番でデッキの一番下に置き、残りを好きな順番でデッキの一番上に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local bottom=Duel.SelectCards(tp,g,0,g:GetCount())
    if bottom:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,bottom),false) end
    local top=g:Filter(function(x) return not bottom:IsContains(x) end,nil)
    if top:GetCount()>0 then aux.ToDeckTopInOrder(tp,top) end
  end)
  c:RegisterEffect(e1)
end
