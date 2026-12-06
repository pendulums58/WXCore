-- WX24-P4-029 光火矢如
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、《無》《無》《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
-- ②対戦相手の白か青のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
    else
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:IsColor(COLOR_WHITE) or x:IsColor(COLOR_BLUE)) end,tp,0,LOCATION_SIGNI,1,1,nil)
    end
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==1 then Duel.Banish(tc) return end
    -- [まで] ターン終了時まで 얻은 【自】
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local h=e2:GetHandler()
      if Duel.CanPayEna(tp2,"{C}{C}{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}{C}{C}") then return end
      if h:IsLocation(LOCATION_SIGNI) then Duel.Banish(h) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
