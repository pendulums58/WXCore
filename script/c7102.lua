-- WXK11-031 コードライド　コスモロケ
-- 【自】《ターン１回》：このシグニが対戦相手のライフクロス１枚をクラッシュしたとき、対戦相手のパワー5000以下のシグニ１体を対象とし、対戦相手のライフクロスがあなたより多い場合、手札を１枚捨ててもよい。そうした場合、それをバニッシュする。
-- 【出】：対戦相手の手札が６枚以上の場合、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트와 같이 트리거하면 턴 플레이어 쪽이 먼저(FAQ 1·2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep) return ep~=tp and Duel.GetCrusher()==e:GetHandler() end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local mine=Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_LIFE,nil):GetCount()<=mine then return end
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(tp) and aux.Discard(tp,1)>0 then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()>=6 then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e2)
end
