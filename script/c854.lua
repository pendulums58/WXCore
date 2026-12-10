-- SPDi37-11 ダーク・ベアトラップ
-- 対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  -- 원래 가진 「アタックしたとき」와 같이 트리거한다(FAQ 1)
  e1:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        -- [まで] ターン終了時まで 얻은 【自】
        local g=Effect.CreateEffect(e:GetHandler())
        g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
        g:SetDescription(aux.Ability(id,0))
        g:SetCode(EVENT_ATTACK)
        g:SetOperation(function(e2)
          local h=e2:GetHandler()
          if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e2,h,-20000) end
        end)
        g:SetReset(RESET_PHASE+PHASE_END)
        x:GrantEffect(g)
      end
    end
  end)
  c:RegisterEffect(e1)
end
