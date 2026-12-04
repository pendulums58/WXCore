-- WXDi-P06-050 ゲット・リメンバー
-- 以下の２つを行う。
-- ①あなたのデッキの上からカードを３枚見る。その中から好きな枚数のカードを好きな順番でデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。
-- ②カードを１枚引く。あなたの場に《コードハート　リメンバ//メモリア》がある場合、代わりにカードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- ①②의 순서(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local top=Duel.SelectCards(tp,g,0,g:GetCount())
      local rest=g:Filter(function(x) return not top:IsContains(x) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
      if top:GetCount()>0 then aux.ToDeckTopInOrder(tp,top) end
    end
    local has=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsCardName(758) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
    Duel.Draw(tp,has and 2 or 1)
  end)
  c:RegisterEffect(e1)
end
