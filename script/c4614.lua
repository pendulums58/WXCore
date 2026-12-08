-- WXDi-CP02-069 杏山カズサ
-- 【起】《ダウン》エナゾーンから＜ブルアカ＞のカード１枚をトラッシュに置く：対戦相手のレベル１のシグニ１体を対象とし、それを手札に戻す。
-- 【絆常】：このシグニのパワーは＋4000される。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local h=e:GetHandler()
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if chk==0 then return not h:IsDown() and g:GetCount()>0 end
    Duel.Down(h)
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==1 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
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
end
