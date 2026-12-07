-- WX25-P3-068 聖天　ヌト
-- 【起】《ダウン》：あなたの他の＜天使＞のシグニを１体まで対象とし、次の対戦相手のターン終了時まで、それとこのシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상 없이 이 시그니만도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_SIGNI,0,0,1,e:GetHandler())
  end)
  e1:SetOperation(function(e)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) then g:AddCard(h) end
    for x in g:Iter() do
      -- [まで] 次の対戦相手のターン終了時まで
      local e1=Effect.CreateEffect(h)
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(4000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
end
