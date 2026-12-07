-- WX25-P2-054 コードハート　ＤンドウバＶ２
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に《ララ・ルー"Third"》がいる場合、対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。このシグニが覚醒状態の場合、代わりに対戦相手のパワー13000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【自】：このシグニがアタックしたとき、あなたの場に他の＜電機＞のシグニがあり対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsCardName(3990) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetHandler():IsAwakened() and 13000 or 5000
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_DENKI),tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()==0 then return end
    local ena=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if ena:GetCount()<2 then return end
    Duel.SendToTrash(Duel.SelectCards(1-tp,ena,1,1),REASON_EFFECT)
  end)
  c:RegisterEffect(e2)
end
