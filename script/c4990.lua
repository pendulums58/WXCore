-- WXDi-P02-018 MC.LION-STANDUP
-- 【出】：あなたのレベル１のシグニ１体を対象とし、ターン終了時まで、それは「【自】《ターン１回》：このシグニがバトルによって対戦相手のシグニをバニッシュしたとき、このシグニをアップする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  -- 업하면 다시 어택할 수 있다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで 얻는 【自】
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_BANISHED)
    g:SetRange(LOCATION_SZONE)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp2,eg,ep,ev,re,r)
      return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e2:GetHandler() and eg:GetFirst():GetOwner()~=tp2
    end)
    g:SetOperation(function(e2) local h=e2:GetHandler() if h:IsLocation(LOCATION_SZONE) then Duel.Up(h) end end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
