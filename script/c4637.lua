-- WXDi-CP02-099 赤司ジュンコ
-- 【起】このシグニを場からトラッシュに置き、エナゾーンから＜ブルアカ＞のカード１枚をトラッシュに置く：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－5000する。
-- 【絆常】：このシグニのパワーは＋4000される。
-- ライフバースト：対戦相手のシグニ１体を対象とし、手札を１枚捨ててもよい。そうした場合、ターン終了時まで、それのパワーを－12000する。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(e:GetHandler(),REASON_COST)
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-5000) end -- [まで]
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_UPDATE_POWER)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.BondCon())
  e2:SetValue(4000)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>=1 and Duel.SelectYesNo(tp) then
      aux.Discard(tp,1)
      aux.AddPower(e,tc,-12000) -- [まで]
    end
  end)
  c:RegisterEffect(lb)
end
