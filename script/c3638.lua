-- WX24-P4-058 中装　ジガネマル
-- 【常】：【シュート】
-- 【自】《ターン１回》：あなたのシグニがバトルによってシグニ１体をバニッシュしたとき、次の対戦相手のターン終了時まで、このシグニのパワーを＋5000する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHOOT)
  e1:SetRange(LOCATION_SIGNI)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local k=Duel.GetBanisher()
    return r&REASON_BATTLE~=0 and k and k:GetControler()==tp and k:IsSigni()
  end)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    -- [まで] 次の対戦相手のターン終了時まで
    if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,5000):SetReset(RESET_PHASE+PHASE_END,2) end
  end)
  c:RegisterEffect(e2)
end
