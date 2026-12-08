-- WX26-P1-117 小書　ナコ
-- 【起】このシグニを場からトラッシュに置く：あなたのシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこのシグニのレベル１につき－1000する。」を得る。
-- ライフバースト：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    return Duel.SendToTrash(e:GetHandler(),REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【自】を得る
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetCode(EVENT_ATTACK)
      g:SetTarget(function(e2,tp2,eg2,ep2,ev2,re2,r2,rp2,chk2)
        if chk2==0 then return true end
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,0,LOCATION_SZONE,1,1,nil)
      end)
      g:SetOperation(function(e2)
        local t2=Duel.GetFirstTarget()
        local lv=e2:GetHandler():GetLevel()
        if t2 and t2:IsLocation(LOCATION_SZONE) and lv>0 then aux.AddPower(e2,t2,-1000*lv) end
      end)
      tc:GrantEffect(g,RESET_PHASE+PHASE_END)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-8000) end
  end)
  c:RegisterEffect(lb)
end
