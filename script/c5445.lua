-- WXDi-P08-058 紅魔　タウィル//メモリア
-- 【自】：対戦相手のアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
-- 【自】：対戦相手のターン終了時、このシグニを場からデッキの一番下に置いてもよい。そうした場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 원래 「アタックしたとき」와는 순서를 고른다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetReset(RESET_PHASE+PHASE_END)
    g:SetOperation(function(e2,tp2)
      local h=e2:GetHandler()
      if Duel.CanPayEna(tp2,"{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}") then return end
      if h:IsLocation(LOCATION_SZONE) then Duel.Banish(h) end
    end)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckBottom(Group.CreateGroup(h),false)
    if h:IsLocation(LOCATION_MDECK) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
end
