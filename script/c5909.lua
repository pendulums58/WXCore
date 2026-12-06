-- WXDi-P15-047 ハナレ//ベノムスプラッシュ
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」を得る。
-- 【出】《黒》《無》《無》《無》《無》：対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」を得る。
local s,id=GetID()
-- [まで] ターン終了時まで 「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－20000する。」
-- 그 시그니 자신의 「アタックしたとき」가 먼저(턴 플레이어), 0 이하가 되면 배틀·데미지는 없다(FAQ 1)
function s.grant(e,tc)
  local g=Effect.CreateEffect(e:GetHandler())
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetOperation(function(e2)
    local h=e2:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e2,h,-20000) end
  end)
  g:SetReset(RESET_PHASE+PHASE_END)
  tc:GrantEffect(g)
end
function s.op(e)
  for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then s.grant(e,x) end end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(s.op)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}{C}{C}{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e2:SetOperation(s.op)
  c:RegisterEffect(e2)
end
