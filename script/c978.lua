-- WX25-P3-066 コードパレス　カンポサ
-- 【常】《相手ターン》：このシグニが中央のシグニゾーンにあるかぎり、このシグニは【シャドウ（レベル２以下のシグニ）】を得る。（このシグニは対戦相手のレベル２以下のシグニによって対象にされない）
-- 【出】：あなたの場に他の＜迷宮＞のシグニがある場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失う。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_SHADOW)
  e0:SetRange(LOCATION_SIGNI)
  e0:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() and e:GetHandler():IsInZone("signi_center") end)
  e0:SetValue(function(e,x) return x and x:IsSigni() and x:GetLevel()<=2 end)
  c:RegisterEffect(e0)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_MEIKYU),tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil) end
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
end
