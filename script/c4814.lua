-- WXDi-P08-041 大装　ハルバード
-- 【自】《ターン１回》：あなたのアップ状態のシグニ１体が対戦相手の、アシストルリグかライフバーストの能力か効果の対象になったとき、《赤》《赤》《赤》《無》を支払ってもよい。そうした場合、対戦相手のライフクロス１枚をクラッシュする。
-- 【出】《赤》手札を１枚捨てる：カードを２枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 된 때 트리거, 그 효과를 처리한 뒤 발동(이 시그니가 없어져도, FAQ 1). 그 효과로 다운돼도(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TARGETED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if rp==tp or not re then return false end
    local src=re:GetHandler()
    if not (re:IsAbilityType(ABILITY_LIFEBURST) or (src and src:IsLocation(LOCATION_ASSIST))) then return false end
    return eg:Filter(function(x) return x:GetControler()==tp and x:IsSigni() and x:IsUp() end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{R}{R}{R}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}{R}{R}{C}") then Duel.Crush(1-tp,1) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}")
  e2:SetCost(aux.DiscardCost(1))
  e2:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e2)
end
