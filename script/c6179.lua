-- WXEX2-66 大罠　スパム
-- 【常】：あなたのすべての領域にある《トラップアイコン》を持たない＜トリック＞のカードは《トラップアイコン》「カードを１枚引くか【エナチャージ１】をする。」を得る。
-- 【自】《ターン１回》：あなたの《トラップアイコン》が発動したとき、カードを１枚引くか【エナチャージ１】をする。
-- 【トラップアイコン】：対戦相手のセンタールリグ１体を対象とし、それを凍結する。
-- ライフバースト：対戦相手のセンタールリグ１体を対象とし、それを凍結する。
local s,id=GetID()
function s.initial_effect(c)
  -- 【常】 「…《トラップアイコン》を持たない＜トリック＞のカードは《トラップアイコン》「…」を得る」는 아직
  -- 이 카드가 【トラップ】으로 발동한 것은 아니다(FAQ 1: 장의 시그니일 때만)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TRAP)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep) return ep==tp end)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_TRAP)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetOperation(function(e,tp)
    local tc=Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil):GetFirst()
    if tc then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e9)
end
