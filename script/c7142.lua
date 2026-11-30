-- WXK11-071 大罠　フーディナ
-- 【自】：対戦相手のシグニ１体が場に出たとき、このシグニを場からトラッシュに置いてもよい。そうした場合、そのシグニをトラッシュに置く。
-- 【起】《黒》《黒》：このシグニをトラッシュから場に出す。（この能力はこのシグニがトラッシュにある場合にしか使用できない）
local s,id=GetID()
function s.initial_effect(c)
  -- 그 시그니의 【出】과 같이 트리거하면 턴 플레이어 쪽이 먼저. 트리거한 뒤 떠나도 처리한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:IsSigni() and x:GetControler()~=tp end)
  e1:SetOperation(function(e,tp,eg)
    local h,x=e:GetHandler(),eg:GetFirst()
    if h:IsLocation(LOCATION_SZONE) and Duel.SendToTrash(h,REASON_EFFECT)>0 and x:IsLocation(LOCATION_SZONE) then Duel.SendToTrash(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 트래시에 있을 때만 쓴다. 에나에서 코스트로 트래시에 둔 이 카드를 낼 수는 없다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_TRASH)
  e2:SetEnaCost("{B}{B}")
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e2)
end
