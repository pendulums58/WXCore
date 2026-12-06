-- WXDi-P14-087 電音部　安倍=シャクジ=摩耶
-- 【自】《ターン１回》：あなたの他の＜電音部＞のシグニが対戦相手のライフクロス１枚をクラッシュしたとき、【エナチャージ１】をする。（あなたのデッキの一番上のカードをエナゾーンに置く）
local s,id=GetID()
s.denon=aux.ClassFilter(0,RACE_DENONBU)  -- ＜電音部＞のシグニ
function s.initial_effect(c)
  -- 【ダブルクラッシュ】로 2장이면 2번 트리거하지만 《ターン１回》라 1번(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    local x=Duel.GetCrusher()
    return ep~=tp and x and x~=e:GetHandler() and x:GetControler()==tp and s.denon(x)
  end)
  e1:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e1)
end
