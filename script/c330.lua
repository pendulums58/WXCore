-- PR-Di033 ドロー・エンハンス
-- カードを２枚引く。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    Duel.PlaceLimitUpper(tp)  -- 이미 있으면 아무 일도 없다(FAQ 1)
  end)
  c:RegisterEffect(e1)
end
