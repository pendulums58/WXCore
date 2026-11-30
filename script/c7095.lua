-- WXK11-024 幻怪姫　オサギツネ
-- 【自】《ターン１回》：あなたが緑のアーツか緑のスペルを使用したとき、あなたのエナゾーンからシグニ１枚を対象とし、それを手札に加えるか【エナチャージ１】をする。
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュからすべてのカードをデッキに加えてもよい。そうした場合、デッキをシャッフルする。この方法でデッキにカードを１５枚以上加えた場合、対象の対戦相手のシグニ１体をエナゾーンに置く。
-- ライフバースト：【エナチャージ２】
local s,id=GetID()
function s.initial_effect(c)
  -- 그 카드의 처리 뒤에 발동하고, 어느 쪽인지는 발동할 때 고른다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_USE_CARD)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) local x=eg:GetFirst() return ep==tp and (x:IsType(TYPE_ARTS) or x:IsType(TYPE_SPELL)) and x:IsColor(COLOR_GREEN) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local can=tc and tc:IsRelateToEffect(e)
    if can and Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 대상은 데크에 넣은 장수와 상관없이 처리할 때 고른다(「対象の」). 「バニッシュされない」로 막지 못한다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil)
    if g:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckShuffle(g,tp)
    if g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil):GetCount()<15 then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(aux.EnaChargeOp(2))
  c:RegisterEffect(e3)
end
