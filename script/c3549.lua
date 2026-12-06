-- WX24-P3-061 聖美　デッサンパン
-- 【自】：あなたのターン終了時、あなたの他の＜美巧＞のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは【シャドウ（レベル２以下のシグニ）】を得る。
-- 【起】《ダウン》：次の対戦相手のターン終了時まで、このシグニは【シャドウ（レベル２以下のシグニ）】を得る。
-- （【シャドウ（レベル２以下のシグニ）】を持つシグニは対戦相手のレベル２以下のシグニによって対象にされない）
local s,id=GetID()
-- [まで] 次の対戦相手のターン終了時まで 【シャドウ（レベル２以下のシグニ）】(내 턴 → 엔드 2번)
local function shadow(e,x)
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetCode(EFFECT_SHADOW)
  e1:SetValue(function(e2,y) return y and y:IsSigni() and y:GetLevel()<=2 end)
  e1:SetReset(RESET_PHASE+PHASE_END,2)
  x:GrantEffect(e1)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local h=e:GetHandler()
    Duel.SelectTarget(tp,function(x) return x~=h and x:IsSigni() and x:IsClass(0,RACE_BIKOU) end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then shadow(e,tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) then shadow(e,h) end
  end)
  c:RegisterEffect(e2)
end
