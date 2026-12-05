-- WXDi-P09-060 幻獣　ミーアキャット
-- 【自】《ターン１回》：あなたのパワー10000以上の＜地獣＞のシグニ１体がバニッシュされたとき、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【自】：あなたのアタックフェイズ開始時、あなたのシグニ１体を対象とし、ターン終了時まで、それのパワーをあなたの場にある＜地獣＞のシグニ１体につき＋2000する。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 2체면 각각 발동(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    local x=eg:GetFirst()
    return ep==tp and x and x:IsClass(0,RACE_CHIJU) and x:GetPreviousPower()>=10000
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if g:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 발동할 때 센 값으로 고정(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local n=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_CHIJU),tp,LOCATION_SZONE,0,nil):GetCount()
    if tc and tc:IsRelateToEffect(e) and n>0 then aux.AddPower(e,tc,2000*n) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(aux.BanishPowerTarget(8000))
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
