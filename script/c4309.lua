-- WX26-P1-046 フルコイン・エンハンス
-- このゲームの間にあなたが《コインアイコン》を得ていない場合、《コインアイコン》×5を得る。このゲームの間、あなたは《コインアイコン》を得られない。あなたのルリグゾーンに【リミットアッパー】１つを置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    if not Duel.HasGainedCoin(tp) then Duel.AddCoin(tp,5) end
    -- [の間] このゲームの間、あなたは《コインアイコン》を得られない
    local nc=Effect.CreateEffect(e:GetHandler())
    nc:SetType(EFFECT_TYPE_FIELD)
    nc:SetCode(EFFECT_NO_COIN_GAIN)
    nc:SetTargetRange(1,0)
    Duel.RegisterEffect(nc,tp)
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
