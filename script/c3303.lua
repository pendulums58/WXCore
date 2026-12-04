-- WXDi-P08-063 コードアート　ピルルク//メモリア
-- 【出】手札からスペルを１枚捨てる：あなたのデッキの上からカードを３枚見る。その中から好きな枚数のカードを好きな順番でデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(1,function(x) return x:IsType(TYPE_SPELL) end))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local keep=Duel.SelectCards(tp,g,0,g:GetCount())
      local rest=g:Filter(function(x) return not keep:IsContains(x) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
      if keep:GetCount()>0 then aux.ToDeckTopInOrder(tp,keep) end
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e1)
end
