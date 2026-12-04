-- WXDi-P05-017 エクストラップ
-- 【出】：対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらは「【自】：このシグニがアタックしたとき、《無》《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  -- 그 시그니 자신의 「アタックしたとき」와 순서는 고른다(FAQ 1)
  e1:SetOperation(function(e,tp)
    for tc in Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil):Iter() do
      -- [まで] ターン終了時まで
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EVENT_ATTACK)
      g:SetReset(RESET_PHASE+PHASE_END)
      g:SetOperation(function(e2,tp2)
        if Duel.CanPayEna(tp2,"{C}{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}{C}") then return end
        Duel.Banish(e2:GetHandler())
      end)
      tc:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
end
