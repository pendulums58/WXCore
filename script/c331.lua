-- WX24-P1-032 シーク・エンハンス
-- あなたのデッキの上からカードを８枚見る。その中からカードを１枚まで手札に加え、残りをデッキに加えてシャッフルする。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,8)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local a=Duel.SelectCards(tp,g,0,1)
      if a:GetCount()>0 then Duel.SendToHand(a) end
      aux.ShuffleDeck(tp)
    end
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
