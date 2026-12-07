-- WX25-CP1-040 羽川ハスミ(体操服)
-- 【常】：【シュート】
-- 【起】《ターン１回》エナゾーンから＜ブルアカ＞のカードを３枚までトラッシュに置く：この方法でトラッシュに置いたカードの枚数と同じレベルの対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- 【絆自】：このシグニがバトルによってシグニ１体をバニッシュしたとき、【エナチャージ１】をする。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHOOT)
  e1:SetRange(LOCATION_SIGNI)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
    if chk==0 then return g:GetCount()>0 end
    e:SetLabel(Duel.SendToTrash(Duel.SelectCards(tp,g,1,3),REASON_COST))
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=e:GetLabel()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==n end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_BANISHED)
  e3:SetRange(LOCATION_SIGNI)
  e3:SetCondition(aux.BondCon(function(e,tp,eg,ep,ev,re,r) return r&REASON_BATTLE~=0 and Duel.GetBanisher()==e:GetHandler() end))
  e3:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e3)
end
