-- WX24-P1-045 羅菌姫　トーチュー・カソー
-- 【自】《ターン１回》：あなたの青のシグニ１体が対戦相手の、能力か効果の対象になったとき、対戦相手は手札を１枚捨てる。
-- 【自】：対戦相手の効果によってこのカードが捨てられたとき、あなたの手札が対戦相手より少ない場合、カードを１枚引く。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニを２体まで対象とし、それらをダウンする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상으로 삼은 효과를 다 처리한 뒤 발동(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TARGETED)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return rp~=tp and eg:Filter(function(x) return x:GetControler()==tp and x:IsSigni() and x:IsColor(COLOR_BLUE) end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return rp~=tp and r&REASON_DISCARD~=0 and r&REASON_EFFECT~=0 and e:GetHandler():IsPreviousLocation(LOCATION_HAND)
  end)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount() then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil) end
  end)
  e3:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(e3)
end
