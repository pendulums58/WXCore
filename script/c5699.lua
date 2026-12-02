-- WXDi-P13-004B UNKNOWN-CODE-RU-
-- 【常】：対戦相手のターンの間、このシグニは【シャドウ】を得る。（このシグニは対戦相手によって対象にされない）
-- 【自】：このシグニがアタックしたとき、カードを１枚引くか【エナチャージ１】をする。
-- 【出】：次のあなたのエナフェイズ終了時まで、このシグニが場にあるかぎり、あなたのセンタールリグのリミットを＋２する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  -- [の間] 【常】
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    -- [の間] 「次のあなたのエナフェイズ終了時まで、このシグニが場にあるかぎり」. 이 시그니가 능력을 잃어도 남는다(FAQ 2: 플레이어에 건다)
    local h=e:GetHandler()
    -- 다음 내 턴: 내 턴에 나오면 2턴 뒤, 상대 턴에 나오면 바로 다음 턴
    local next_turn=Duel.GetTurnCount()+(Duel.GetTurnPlayer()==tp and 2 or 1)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_UPDATE_LIMIT)
    e1:SetTargetRange(LOCATION_LRIG,0)
    e1:SetValue(2)
    e1:SetCondition(function()
      if not h:IsLocation(LOCATION_SZONE) then return false end
      local t=Duel.GetTurnCount()
      return t<next_turn or (t==next_turn and Duel.GetPhase()<=PHASE_ENA)
    end)
    e1:SetReset(RESET_PHASE+PHASE_END,3)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
