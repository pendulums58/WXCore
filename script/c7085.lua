-- WXK11-014 闘争の記憶　リルＶＳカーニバル
-- 【常】：グロウフェイズの間、無色ではないルリグにグロウするためのエナコストは《赤×0》になる。
-- （すべてのプレイヤーに影響する）
-- 【起】《ターン１回》《アタックフェイズアイコン》《コインアイコン》：あなたの手札からシグニ１枚を場に出す。そのシグニの【出】能力は発動しない。ターン終了時まで、そのシグニを《サーバント　ＺＥＲＯ》にする。
-- 【起】《ターン１回》《アタックフェイズアイコン》《コインアイコン》：対戦相手のシグニ１体を対象とし、それをバニッシュする。あなたにダメージを与える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 양쪽 플레이어. 에나 코스트만이고 그 밖의 코스트는 낸다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GROW_COST_ZERO)
  e1:SetRange(LOCATION_KEY)
  e1:SetTargetRange(1,1)
  e1:SetCondition(function() return Duel.GetPhase()==PHASE_GROW end)
  e1:SetTarget(function(e,x) return x:GetColor()~=0 end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_KEY)
  e2:SetTiming(TIMING_ATTACK)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    -- 나오기 전에 레벨·리미트·한정 조건을 본다(FAQ 3). 그 뒤 《サーバント　ＺＥＲＯ》(FAQ 2)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_HAND,0,nil)
    if g:GetCount()==0 then return end
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if Duel.PutOnField(x,tp,true) then Duel.BecomeCopy(x,aux.SERVANT_ZERO,RESET_PHASE+PHASE_END) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_KEY)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCountLimit(1)
  e3:SetCoinCost(1)
  -- 상대 시그니가 없어도 쓸 수 있고 대미지는 받는다(FAQ 5). 크러시된 카드의 라이프 버스트는 발동한다(FAQ 4)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
    Duel.Damage(tp)
  end)
  c:RegisterEffect(e3)
end
