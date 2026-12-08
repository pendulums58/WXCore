-- WX26-P1-047 モアコイン・エンハンス
-- 《コインアイコン》を得る。あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、残りを好きな順番でデッキの一番下に置く。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    Duel.AddCoin(tp,1)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then
      Duel.ConfirmCards(tp,g)
      local sg=Duel.SelectCards(tp,g,0,1)
      if sg:GetCount()>0 then Duel.SendToHand(sg,REASON_EFFECT) end
      local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
    end
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
