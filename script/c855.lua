-- WX24-P1-031 プロフィット・エンハンス
-- カードを１枚引き【エナチャージ１】をする。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.EnaCharge(tp,1)
    -- 1개까지. 이미 있으면 아무 일도 없다(FAQ 1)
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
