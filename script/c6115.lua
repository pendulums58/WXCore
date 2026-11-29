-- WXEX2-02 星占の巫女　リメンバ・レイトナイト
-- 【常】：対戦相手のルリグの【起】能力の使用コストは、対戦相手の場にある凍結状態のシグニ１体につき《無×1》増える。
-- 【自】《ターン１回》：対戦相手のシグニ１体が凍結状態になったとき、対戦相手は手札を１枚捨てる。
-- 【出】：対戦相手のすべてのシグニを凍結する。
-- 【起】《アタックフェイズアイコン》エクシード１：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。
local s,id=GetID()
s.frozen=function(x) return x:IsSigni() and x:IsFrozen() end
function s.initial_effect(c)
  -- [の間] 【常】 엑시드 【起】도 늘어난다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_IGNITION_COST_UP)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(0,1)
  e1:SetEnaCost("{C}")
  e1:SetValue(function(e) return Duel.GetMatchingGroup(s.frozen,e:GetHandlerPlayer(),0,LOCATION_SZONE,nil):GetCount() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_FROZEN)
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg) return eg:GetFirst():GetControler()~=tp end)
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do Duel.Freeze(x) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_LRIG)
  e4:SetTiming(TIMING_ATTACK)
  e4:SetExceedCost(1)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
  end)
  c:RegisterEffect(e4)
end
