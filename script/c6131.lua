-- WXEX2-18 アイヤイ★フォーカード
-- 【自】《ターン１回》：あなたの＜遊具＞のシグニ１体がアタックしたとき、そのシグニをアップする。
-- 【起】《ターン１回》《緑×0》：対戦相手のシグニ１体を対象とし、レゾナではないあなたの＜遊具＞のシグニ１体をバニッシュする。そうした場合、それをエナゾーンに置く。
-- 【起】《アタックフェイズアイコン》《コインアイコン》《コインアイコン》：【エナチャージ３】をする。その後、あなたのエナゾーンから＜遊具＞のシグニを５枚まで対象とし、それらを手札に加える。
local s,id=GetID()
s.yugu=aux.ClassFilter(0,RACE_YUGU)
function s.initial_effect(c)
  -- 처음 어택에서 반드시(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and x:GetControler()==tp and s.yugu(x) end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if x:IsLocation(LOCATION_SZONE) then Duel.Up(x) end
  end)
  c:RegisterEffect(e1)
  -- 「バニッシュされない」 시그니도 에나로(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local x=Duel.SelectCards(tp,Duel.GetMatchingGroup(function(w) return s.yugu(w) and not w:IsType(TYPE_RESONA) end,tp,LOCATION_SZONE,0,nil),1,1):GetFirst()
    if not x or Duel.Banish(x)==0 then return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  -- 에나 차지로 놓인 카드도(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCoinCost(2)
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,3)
    local g=Duel.SelectTarget(tp,s.yugu,tp,LOCATION_ENA,0,0,5,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
