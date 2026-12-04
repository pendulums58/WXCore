-- WXDi-P05-031 まほまほ☆べーん
-- 【出】：このターン、対戦相手はパワーが10000以下のシグニでアタックできない。
-- 【出】手札を３枚まで捨てる：この方法で捨てたカードの枚数と同じ数の対戦相手のシグニを対象とし、ターン終了時まで、それらのパワーをそれぞれ－5000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 뒤에 나온 시그니도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_ATTACK)
    e1:SetTargetRange(0,LOCATION_SZONE)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:GetPower()<=10000 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  -- 버린 장수와 같은 수를 대상으로 하지 못하면 아무것도 하지 않는다(FAQ 2·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    e:SetLabel(Duel.SendToTrash(Duel.SelectDiscard(tp,1,3),REASON_COST+REASON_DISCARD))
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=e:GetLabel()
    if n>0 and Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):GetCount()>=n then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,n,n,nil) end
  end)
  e2:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil):Iter() do aux.AddPower(e,tc,-5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
