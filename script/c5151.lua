-- WXDi-P04-038 コードラビリンス　ノートルダム
-- 【自】《ターン１回》：メインフェイズとアタックフェイズの間、対戦相手がカードを１枚引いたとき、対戦相手は手札を１枚捨てる。
-- 【自】：このシグニがバニッシュされたとき、手札を２枚捨ててもよい。そうした場合、このシグニをエナゾーンからダウン状態で場に出す。
-- ライフバースト：対戦相手のシグニ１体を対象とし、手札を２枚捨ててもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 1장째에 트리거하고 그 효과가 끝난 뒤 한 번(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_DRAW_ONE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    local ph=Duel.GetPhase()
    return ep~=tp and (ph==PHASE_MAIN or ph==PHASE_ATTACK)
  end)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
  -- 다른 빈 시그니 존에 내도 된다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,2)==2 and h:IsLocation(LOCATION_ENA) then Duel.PutOnField(h,tp,false,true) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()<2 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,2)==2 and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
end
