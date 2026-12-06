-- WX24-P2-041 チャージ・エンハンス
-- 【エナチャージ２】をする。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,2)
    -- 1개까지(FAQ 1)
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
