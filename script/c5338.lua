-- WXDi-P07-006 発進！WIXOSSロボ (ピース)
-- このゲームの間にあなたが《コインアイコン》を得ていない場合、《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》を得る。このゲームの間、あなたは《コインアイコン》を得られない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    if not Duel.HasGainedCoin(tp) then Duel.AddCoin(tp,5) end
    -- [の間] 「このゲームの間」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_COIN_GAIN)
    e1:SetTargetRange(1,0)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
