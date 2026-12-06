-- WXDi-P16-059 小装　デウス//THE DOOR
-- 【常】：このシグニは同じシグニゾーンに【ゲート】があるかぎり、「【常】：対戦相手は追加で《無》を支払わないかぎり【ガード】ができない。」を得る。
-- 【自】：あなたのターン終了時、あなたの場に【ゲート】がある場合、あなたのシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは【シャドウ（レベル２以下）】を得る。（このシグニは対戦相手のレベル２以下のルリグとレベル２以下のシグニによって対象にされない）
local s,id=GetID()
function s.gated(x) local z=x:GetZone() return z~=nil and Duel.HasGate(z) end
function s.anygate(tp)
  for _,z in ipairs(Duel.GetSigniZones(tp)) do if Duel.HasGate(z) then return true end end
  return false
end
function s.initial_effect(c)
  -- [の間] 【常】 「【常】：対戦相手は追加で《無》を支払わないかぎり【ガード】ができない。」. 둘이면 겹친다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GUARD_COST)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,1)
  e1:SetLabel(GUARD_COST_ENA)
  e1:SetValue(1)
  e1:SetCondition(function(e) return s.gated(e:GetHandler()) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and s.anygate(tp) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 다음 상대 턴 종료 시까지
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SHADOW)
    e1:SetValue(function(e2,x) return x~=nil and x:GetLevel()<=2 end)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    tc:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
end
