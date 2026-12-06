-- WXDi-P16-046 刃・ミカエラ
-- 【出】：対戦相手のシグニを２体まで対象とし、それらをダウンする。
-- 【出】手札を２枚捨てる：あなたのライフクロスの枚数が対戦相手より少ない場合、対戦相手のシグニ１体を対象とし、それをダウンする。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e1:SetOperation(function(e)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.Down(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(aux.DiscardCost(2))
  e2:SetOperation(function(e,tp)
    local a=Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()
    local b=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LIFE,nil):GetCount()
    if a>=b then return end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.Down(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
