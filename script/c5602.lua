-- WXDi-P11-045 翠天姫　オーベロン
-- 【常】：あなたのエナゾーンに＜天使＞のシグニが３枚以上あるかぎり、このシグニのパワーは＋3000される。
-- 【自】：あなたのアタックフェイズ開始時、あなたのトラッシュから＜天使＞のシグニ１枚を対象とし、それをエナゾーンに置く。
-- 【自】：対戦相手のターンの間、このシグニが場を離れたとき、あなたのエナゾーンから＜天使＞のシグニを１枚まで対象とし、それを手札に加える。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
s.tenshi=aux.ClassFilter(0,RACE_TENSHI)
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(s.tenshi,e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>=3 end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.tenshi,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e2)
  -- 바니시돼 에나에 간 이 시그니도 고를 수 있다(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_LEAVE_FIELD)
  e3:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.tenshi,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e4:SetOperation(aux.BanishOp)
  c:RegisterEffect(e4)
end
