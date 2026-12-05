-- WXDi-P09-053 羅星　タテーザ
-- 【出】：あなたのレベル１のシグニを２体まで対象とし、次の対戦相手のターン終了時まで、それらは「【常】：対戦相手のターンの間、【シャドウ（レベル２以下のシグニ）】を得る。」を得る。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,LOCATION_SZONE,0,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    local n=Duel.GetTurnPlayer()==tp and 2 or 1
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then
        -- [まで] 次の対戦相手のターン終了時まで 얻는다. 레벨 2 이하 시그니의 라이프 버스트도(FAQ 1)
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetDescription(aux.Ability(id,0))
        e1:SetCode(EFFECT_SHADOW)
        e1:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetHandlerPlayer() end)
        e1:SetValue(function(e2,x) return x and x:IsSigni() and x:GetLevel()<=2 end)
        e1:SetReset(RESET_PHASE+PHASE_END,n)
        tc:GrantEffect(e1)
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_CANNOT_ATTACK)
      e1:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(e1)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
