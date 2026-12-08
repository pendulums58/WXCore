-- WX26-P1-103 翠将　ポール・バニヤン
-- 【起】《ダウン》：あなたのデッキの一番上を公開する。そのカードが＜武勇＞のシグニの場合、【エナチャージ１】をする。
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがルリグによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(aux.SelfDownCost)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,1):GetFirst()
    if not top then return end
    Duel.RevealCards(top)
    if top:IsSigni() and top:IsClass(0, RACE_BUYU) then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] 次にルリグによってダメージを受ける場合、代わりにダメージを受けない
    local nd=Effect.CreateEffect(e:GetHandler())
    nd:SetType(EFFECT_TYPE_FIELD)
    nd:SetCode(EFFECT_NO_DAMAGE)
    nd:SetProperty(EFFECT_FLAG_NEXT_USE)
    nd:SetTargetRange(1,0)
    nd:SetTarget(function(e2,src) return src and src:IsType(TYPE_LRIG) end)
    nd:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(nd,tp)
  end)
  c:RegisterEffect(lb)
end
