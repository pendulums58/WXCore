-- WX24-P4-001 フレンドシップ・フレイム
-- 対戦相手のルリグ１体を対象とし、ターン終了時まで、それは「【常】：《無》《無》《無》《無》を支払わないかぎりアタックできない。」を得る。対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、《無》《無》《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,0,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets()
    local l=g:Filter(function(y) return not y:IsSigni() end,nil):GetFirst()
    local x=g:Filter(Card.IsSigni,nil):GetFirst()
    if l and l:IsRelateToEffect(e) then
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetDescription(aux.Stringid(id,0))
      e1:SetCode(EFFECT_ATTACK_COST)
      e1:SetEnaCost("{C}{C}{C}{C}")
      e1:SetReset(RESET_PHASE+PHASE_END)
      l:GrantEffect(e1)
    end
    if x and x:IsRelateToEffect(e) then
      -- 원래 가진 「アタックしたとき」도 같이 트리거(FAQ 1)
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,1))
      g:SetCode(EVENT_ATTACK)
      g:SetOperation(function(e2,tp2)
        local h=e2:GetHandler()
        if Duel.CanPayEna(tp2,"{C}{C}{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}{C}{C}") then return end
        if h:IsLocation(LOCATION_SIGNI) then Duel.Banish(h) end
      end)
      g:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
end
