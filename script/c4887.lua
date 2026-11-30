-- WXDi-P00-061 蒼天　ヒュプノス
-- 【自】：このシグニがバトルによって凍結状態のシグニをバニッシュしたとき、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 바니시된 뒤에는 동결 상태를 알 수 없어 배틀이 정해질 때 상대를 기억한다(WXK02-054와 같은 방식)
  local frozen=nil
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e0:SetCode(EVENT_BATTLE)
  e0:SetOperation(function(e,tp)
    local x=Duel.GetBattleOpponent()
    frozen=x and x:IsFrozen() and x or nil
  end)
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() and frozen~=nil and eg:IsContains(frozen)
  end)
  e1:SetOperation(function(e,tp)
    frozen=nil
    aux.Discard(1-tp,1)
  end)
  c:RegisterEffect(e1)
end
