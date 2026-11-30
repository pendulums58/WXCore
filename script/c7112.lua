-- WXK11-041 幻蟲　アラクネ・パイダ
-- 【常】：このシグニのパワーは場にある【チャーム】１枚につき＋1000される。
-- 【自】：各アタックフェイズ開始時、対戦相手のトラッシュから対象のカード１枚を対象の対戦相手のシグニ１体の【チャーム】にする。
-- 【自】《ターン１回》：【チャーム】が付いているシグニ１体がバニッシュされたとき、そのシグニよりパワーの低い対戦相手のシグニ１体を対象とし、それをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 양쪽 장의 【チャーム】(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e)
    local n=0
    for x in Duel.GetMatchingGroup(Card.IsSigni,0,LOCATION_SZONE,LOCATION_SZONE,nil):Iter() do if x:GetCharm() then n=n+1 end end
    return n*1000
  end)
  c:RegisterEffect(e1)
  -- 강제. 트래시와 상대 시그니가 있으면 둘 다 대상(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_TRASH,1,1,nil)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:GetCharm() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local card,host
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        if x:IsLocation(LOCATION_TRASH) then card=x else host=x end
      end
    end
    if card and host then Duel.Charm(card,host) end
  end)
  c:RegisterEffect(e2)
  -- 강제. 맞는 시그니가 없어도 발동한 것(FAQ 2). 「バニッシュされない」로 막지 못한다(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_BANISHED)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCondition(function(e,tp,eg) return eg:GetFirst():IsPreviousCharmed() end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local p=eg:GetFirst():GetPreviousPower()
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<p end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e3)
end
