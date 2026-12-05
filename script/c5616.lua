-- WXDi-P11-064 蒼天　タマ//メモリア
-- 【自】《ターン１回》：あなたのターンの間、あなたの他の＜天使＞のシグニ１体が場に出るか、あなたの効果によって対戦相手が手札を１枚捨てたとき、次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 두 사건이 《ターン１回》를 같이 쓴다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return s.ok(e,tp) and x and x~=e:GetHandler() and x:GetControler()==tp and x:IsSigni() and x:IsClass(0,RACE_TENSHI)
  end)
  e1:SetOperation(s.op)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    local x=eg:GetFirst()
    return s.ok(e,tp) and rp==tp and r&REASON_DISCARD~=0 and r&REASON_EFFECT~=0 and x and x:GetOwner()~=tp and x:IsPreviousLocation(LOCATION_HAND)
  end)
  e2:SetOperation(s.op)
  c:RegisterEffect(e2)
end
s.turn={}
function s.ok(e,tp) return Duel.GetTurnPlayer()==tp and s.turn[e:GetHandler():GetFieldID()]~=Duel.GetTurnCount() end
function s.op(e,tp)
  local h=e:GetHandler()
  if s.turn[h:GetFieldID()]==Duel.GetTurnCount() then return end
  s.turn[h:GetFieldID()]=Duel.GetTurnCount()
  if not h:IsLocation(LOCATION_SZONE) then return end
  -- [まで] 次の対戦相手のターン終了時まで
  local e1=Effect.CreateEffect(h)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetValue(4000)
  e1:SetReset(RESET_PHASE+PHASE_END,2)
  h:RegisterEffect(e1)
end
