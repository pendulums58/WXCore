-- WX26-P1-081 紅将　トヨヒサ
-- 【起】《ダウン》エナゾーンから＜武勇＞のシグニ２枚をトラッシュに置く：あなたの他の＜武勇＞のシグニ１体を対象とし、ターン終了時まで、それは「【常】：あなたの場に《ライズアイコン》を持つシグニがあるかぎり、このシグニは【アサシン】を得る。」を得る。
-- ライフバースト：対戦相手のパワー12000以下のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local h=e:GetHandler()
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_BUYU) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,0) and eg:GetCount()>=2 end
    if not aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,1) then return false end
    local sg=Duel.SelectCards(tp,eg,2,2)
    return sg:GetCount()==2 and Duel.SendToTrash(sg,REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0, RACE_BUYU) end,tp,LOCATION_SZONE,0,1,1,e:GetHandler())
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【常】（アサシン）を得る
      local a=Effect.CreateEffect(e:GetHandler())
      a:SetType(EFFECT_TYPE_SINGLE)
      a:SetCode(EFFECT_ASSASSIN)
      a:SetRange(LOCATION_SZONE)
      a:SetCondition(function(e2)
        return Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:HasRiseIcon() end,e2:GetHandlerPlayer(),LOCATION_SZONE,0,nil):GetCount()>0
      end)
      tc:GrantEffect(a,RESET_PHASE+PHASE_END)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=12000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) then
      if Duel.PayEna(tp,"{C}") then Duel.Banish(tc,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(lb)
end
