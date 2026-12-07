-- WX25-P2-038 給油火業
-- 対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、《無》《無》《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。手札を１枚捨て、カードを２枚引く。（手札を捨てられなくてもカードを引ける）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2,tp2)
        local me=e2:GetHandler()
        if Duel.CanPayEna(tp2,"{C}{C}{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}{C}{C}") then return end
        if me:IsLocation(LOCATION_SIGNI) then Duel.Banish(me) end
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(g)
    end
    aux.Discard(tp,1)
    Duel.Draw(tp,2)
  end)
  c:RegisterEffect(e1)
end
