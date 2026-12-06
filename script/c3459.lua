-- WX24-P2-044 遊月・レッドジャスパー
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、《無》《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
-- 【出】《赤》《無》《無》《無》《無》：対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらは「【自】：このシグニがアタックしたとき、《無》《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
local s,id=GetID()
-- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、《無》×3を支払わないかぎり、このシグニをバニッシュする。」. 둘 다 걸리면 《無》×6(FAQ 1)
local function grant(e,x)
  local g=Effect.CreateEffect(e:GetHandler())
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e2,tp2)
    local h=e2:GetHandler()
    if Duel.CanPayEna(tp2,"{C}{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}{C}") then return end
    if h:IsLocation(LOCATION_SIGNI) then Duel.Banish(h) end
  end)
  g:SetReset(RESET_PHASE+PHASE_END)
  x:GrantEffect(g)
end
function s.initial_effect(c)
  for i,n in ipairs{1,2} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if n==2 then e1:SetEnaCost("{R}{C}{C}{C}{C}") end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,n==1 and 1 or 0,n,nil)
    end)
    e1:SetOperation(function(e)
      for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then grant(e,x) end end
    end)
    c:RegisterEffect(e1)
  end
end
