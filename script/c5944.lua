-- WXDi-P15-083 GATE　DRIVE
-- 同じシグニゾーンに【ゲート】があるあなたのシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手のシグニ１体を対象とし、対戦相手が手札を３枚捨てないかぎり、ターン終了時まで、それのパワーを－8000する。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、それをデッキの一番下に置く。
local s,id=GetID()
function s.gated(x) local z=x:GetZone() return z~=nil and Duel.HasGate(z) end
function s.anygate(tp)
  for _,z in ipairs(Duel.GetSigniZones(tp)) do if Duel.HasGate(z) then return true end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and s.gated(x) end,tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、…対戦相手が手札を３枚捨てないかぎり、…－8000する。」
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,Card.IsSigni,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    g:SetOperation(function(e2,tp2)
      local x=Duel.GetFirstTarget()
      if not (x and x:IsRelateToEffect(e2)) then return end
      if Duel.GetMatchingGroup(nil,1-tp2,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(1-tp2) and aux.Discard(1-tp2,3)==3 then return end
      aux.AddPower(e2,x,-8000)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0) or not Duel.SelectYesNo(tp) then return end
    if (aux.Discard(tp,1)>0) and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e2)
end
