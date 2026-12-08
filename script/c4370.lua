-- WX26-P1-113 中罠　ジメンシ
-- 【起】《ダウン》エナゾーンから＜トリック＞のシグニ１枚をトラッシュに置く：あなたのトラッシュから＜トリック＞のシグニ１枚を対象とし、それを場に出す。
-- ライフバースト：対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_TRICK) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,0) and eg:GetCount()>0 end
    if not aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,1) then return false end
    local sg=Duel.SelectCards(tp,eg,1,1)
    return sg:GetCount()==1 and Duel.SendToTrash(sg,REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0, RACE_TRICK) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_TRASH) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) then
      if Duel.PayEna(tp,"{C}") then aux.AddPower(e,tc,-12000) end
    end
  end)
  c:RegisterEffect(lb)
end
