-- WX24-P2-050 幻闘竜姫　スヴァローグ
-- 【自】：アタックフェイズの間、対戦相手のエナゾーンにカード１枚が置かれたとき、対戦相手のエナゾーンにカードが３枚以上あり、このターンにこの能力でカードをトラッシュに置いていない場合、そのカードをトラッシュに置く。
-- 【自】：このシグニがアタックしたとき、あなたの場に《熾炎舞　遊月・参》がいる場合、対戦相手のパワー12000以下のシグニ１体を対象とし、あなたのエナゾーンから＜龍獣＞のシグニ２枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
s.used={}  -- 객체 번호 → 이 능력으로 트래시에 둔 턴
function s.initial_effect(c)
  -- 카드마다 트리거, 먼저 처리한 쪽만 둔다(FAQ 1). 장에 있을 때 놓인 카드만(FAQ 2·3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_ENA)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return Duel.GetPhase()==PHASE_ATTACK and x and x:GetOwner()~=tp and s.used[e:GetHandler():GetFieldID()]~=Duel.GetTurnCount()
  end)
  e1:SetOperation(function(e,tp,eg)
    local h,x=e:GetHandler(),eg:GetFirst()
    if s.used[h:GetFieldID()]==Duel.GetTurnCount() or not (x and x:IsLocation(LOCATION_ENA)) then return end
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()<3 then return end
    s.used[h:GetFieldID()]=Duel.GetTurnCount()
    Duel.SendToTrash(x,REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3439) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e2:SetTarget(aux.BanishPowerTarget(12000))
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local g=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_RYUJU),tp,LOCATION_ENA,0,nil)
    if g:GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(Duel.SelectCards(tp,g,2,2),REASON_EFFECT)
    Duel.Banish(tc)
  end)
  c:RegisterEffect(e2)
end
