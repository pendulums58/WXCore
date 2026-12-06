-- WX24-P3-083 翠美　エッチング
-- 【常】：あなたのエナゾーンに＜美巧＞のシグニがあるかぎり、このシグニのパワーは＋2000される。
-- 【起】《ダウン》エナゾーンから＜美巧＞のシグニ１枚をトラッシュに置く：対戦相手のパワー5000以下のシグニ１体を対象とし、それをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_BIKOU),e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>0 end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local ena=aux.EnaTrashCost(1,aux.ClassFilter(0,RACE_BIKOU))
    if chk==0 then return aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,0) and ena(e,tp,eg,ep,ev,re,r,rp,0) end
    aux.SelfDownCost(e,tp,eg,ep,ev,re,r,rp,1)
    ena(e,tp,eg,ep,ev,re,r,rp,1)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e2)
end
