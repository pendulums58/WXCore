-- WX25-P1-050 メル・バーサク
-- 【出】：次の対戦相手のターンの間、対戦相手はアーツとスペルと【起】能力を使用できない。
-- 【出】：あなたのエナゾーンからカードを２枚まで対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 【絆起】도 【起】(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [の間] 次の対戦相手のターンの間
    local now=Duel.GetTurnCount()
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    local con=function() return Duel.GetTurnPlayer()~=tp and Duel.GetTurnCount()>now end
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_USE)
    e1:SetTargetRange(0,1)
    e1:SetTarget(function(e2,x) return x:IsType(TYPE_SPELL) or x:IsType(TYPE_ARTS) end)
    e1:SetCondition(con)
    e1:SetReset(RESET_PHASE+PHASE_END,n)
    Duel.RegisterEffect(e1,tp)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_DISABLE_ABILITY)
    e2:SetTargetRange(0,LOCATION_FIELD+LOCATION_HAND+LOCATION_TRASH+LOCATION_ENA)
    e2:SetValue(ABILITY_IGNITION)
    e2:SetCondition(con)
    e2:SetReset(RESET_PHASE+PHASE_END,n)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,LOCATION_ENA,0,0,2,nil)
  end)
  e2:SetOperation(function(e)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e2)
end
