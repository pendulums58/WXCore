-- WX24-P2-085 羅植　ヤドリギ
-- 【常】：あなたのエナゾーンに＜植物＞のシグニがあるかぎり、このシグニのパワーは＋3000される。
-- 【自】：あなたのメインフェイズ開始時、あなたのエナゾーンからレベル３の＜植物＞のシグニを１枚まで対象とし、それと場にあるこのシグニの場所を入れ替える。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_SHOKUBUTSU),e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>0 end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 나온 시그니의 【出】은 발동(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_SHOKUBUTSU) and x:GetLevel()==3 end,tp,LOCATION_ENA,0,0,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local y,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (y and y:IsRelateToEffect(e)) or not h:IsLocation(LOCATION_SIGNI) or not Duel.CanPutInstead(y,h) then return end
    local z=h:GetZone()
    Duel.SendToEna(h)
    Duel.PutOnField(y,tp,false,false,true,z)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
end
