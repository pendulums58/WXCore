-- WXDi-P07-069 蒼魔　スキュラ
-- 【自】：このシグニがアタックしたとき、対戦相手は手札を１枚捨てる。
-- 【出】：あなたは手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e1)
  -- 패가 없으면 아무 일도 없다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp) aux.Discard(tp,1) end)
  c:RegisterEffect(e2)
end
