-- WXDi-P13-042 ミュウ　－　サカハチ
-- 【出】：あなたのトラッシュからシグニ１枚を対象とし、それを能力を持たないシグニとして場に出す。ターン終了時、それを場からトラッシュに置く。
-- 【出】《黒》《無》《無》《無》《無》：あなたのトラッシュからシグニを２枚まで対象とし、それらを能力を持たないシグニとして場に出す。ターン終了時、それらを場からトラッシュに置く。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
-- 트래시의 시그니를 능력이 없는 시그니로 낸다. 턴 종료 시 장에 남은 것을 트래시에(시그니 아래로 간 것은 그대로, FAQ 1).
-- 【ライズ】는 나오기 전까지 능력이 있어 조건을 채워야 하고, 【ハーモニー】는 발동하지 않는다(FAQ 2·3)
function s.put(e,tp)
  local out=Group.CreateGroup()
  for x in Duel.GetTargets():Iter() do
    if x:IsRelateToEffect(e) and Duel.PutOnField(x,tp) then
      out:AddCard(x)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      x:RegisterEffect(e1)
    end
  end
  if out:GetCount()==0 then return end
  local e2=Effect.CreateEffect(e:GetHandler())
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetCode(EVENT_TURN_END)
  e2:SetOperation(function()
    local g=out:Filter(function(x) return x:IsLocation(LOCATION_SZONE) end,nil)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  e2:SetReset(RESET_PHASE+PHASE_END)
  Duel.RegisterEffect(e2,tp)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(s.put)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}{C}{C}{C}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e2:SetOperation(s.put)
  c:RegisterEffect(e2)
end
