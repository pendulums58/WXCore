-- WX25-P1-046 エクスチェンジ・エンハンス
-- あなたの手札からカードを５枚まで好きな順番でデッキの一番下に置く。この方法でデッキに移動したカードの枚数に１を加えた枚数のカードを引く。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local g=Duel.SelectCards(tp,h,0,math.min(5,h:GetCount()))
    local n=0
    if g:GetCount()>0 then
      Duel.SendToDeckBottom(Duel.SelectOrder(tp,g),false)
      n=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil):GetCount()
    end
    -- 0장이어도 1장 뽑는다(FAQ 1)
    Duel.Draw(tp,n+1)
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
