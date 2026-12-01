-- WXDi-P02-040 蒼天姫　アマビエ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に＜天使＞のシグニが３体以上ある場合、カードを１枚引く。
-- 【自】：このシグニがアタックしたとき、あなたのトラッシュに＜天使＞のシグニが１５枚以上ある場合、対戦相手のルリグ１体を対象とし、《青》《無》を支払ってもよい。そうした場合、それを凍結する。
-- ライフバースト：あなたのトラッシュから、対象のレベル２の＜天使＞のシグニ１枚を手札に加えて対象のレベル１の＜天使＞のシグニ１枚を場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_SZONE,0,nil):GetCount()>=3
  end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  -- 15장 이상은 코스트를 내기 전에 본다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetCondition(function(e,tp) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_TRASH,0,nil):GetCount()>=15 end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{B}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{B}{C}") then Duel.Freeze(tc) end
  end)
  c:RegisterEffect(e2)
  local a,b=nil,nil  -- 패에 넣을 레벨 2, 장에 낼 레벨 1
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local f=aux.ClassFilter(0,RACE_TENSHI)
    a=Duel.SelectTarget(tp,function(x) return f(x) and x:GetLevel()==2 end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    b=Duel.SelectTarget(tp,function(x) return f(x) and x:GetLevel()==1 end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
  end)
  e3:SetOperation(function(e,tp)
    if a and a:IsRelateToEffect(e) then Duel.SendToHand(a) end
    if b and b:IsRelateToEffect(e) then Duel.PutOnField(b,tp) end
  end)
  c:RegisterEffect(e3)
end
