-- WX24-P1-064 溶岩の波乗
-- あなたの＜宝石＞のシグニ１体を対象とし、ターン終了時まで、それは「【常】：あなたの手札が２枚以下であるかぎり、このシグニは【アサシン】を得る。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_HOUSEKI),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで 얻은 【常】([の間] 패 2장 이하인 동안)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCode(EFFECT_ASSASSIN)
    e1:SetCondition(function(e2) return Duel.GetMatchingGroup(nil,e2:GetHandlerPlayer(),LOCATION_HAND,0,nil):GetCount()<=2 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(e1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
