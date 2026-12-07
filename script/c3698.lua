-- WX25-CD1-16 春日ツバキ
-- 【出】手札から＜ブルアカ＞のカードを１枚エナゾーンに置く：次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。
-- 【絆常】：【シャドウ（パワー8000以下のシグニ）】（このシグニは対戦相手のパワー8000以下のシグニによって対象にされない）
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンから＜ブルアカ＞のシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local function hand_to_ena(e,tp,eg,ep,ev,re,r,rp,chk)
  if chk==0 then return Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil):GetCount()>0 end
  Duel.SendToEna(Duel.SelectCards(tp,Duel.GetMatchingGroup(ba,tp,LOCATION_HAND,0,nil),1,1),REASON_COST)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(hand_to_ena)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(4000)
    e1:SetReset(RESET_PHASE+PHASE_END,(Duel.GetTurnPlayer()==tp and 2 or 3))
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_SHADOW)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(function(e,x) return x~=nil and x:IsSigni() and x:GetPower()<=8000 end)
  c:RegisterEffect(eb)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and ba(y) end,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not x then return end
    if Duel.CanPutAll(Group.CreateGroup(x),tp) and Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then Duel.PutOnField(x,tp) else Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e3)
end
