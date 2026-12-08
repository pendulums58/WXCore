-- WX26-P1-080 紅将　アーラシュ
-- 【出】エナゾーンから＜武勇＞のシグニ１枚をトラッシュに置く：対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。あなたの場に《ライズアイコン》を持つレベル３以上のシグニがある場合、代わりに対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：対戦相手のエナゾーンから対戦相手のセンタールリグと共通する色を持たないカード１枚を対象とし、それをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local eg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0, RACE_BUYU) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return eg:GetCount()>0 end
    local sg=Duel.SelectCards(tp,eg,1,1)
    return sg:GetCount()==1 and Duel.SendToTrash(sg,REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local has=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:HasRiseIcon() and x:GetLevel()>=3 end,tp,LOCATION_SZONE,0,nil):GetCount()>0
    local lim=has and 8000 or 5000
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=lim end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(2)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local cl=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    local col=cl and cl:GetColor() or 0
    Duel.SelectTarget(tp,function(x) return (x:GetColor()&col)==0 end,tp,0,LOCATION_ENA,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_ENA) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
