-- WXDi-P08-030 リル・祈祷
-- 【出】：対戦相手は自分のシグニを好きな数選ぶ。このターン、対戦相手は選んだシグニで可能ならばアタックしなければならず、それら以外のシグニでアタックできない。
-- 【出】《無》《無》《無》：このターン、対戦相手のシグニ１体がアタックしたとき、そのアタックがこのターンで二度目以降の対戦相手によるアタックの場合、そのシグニをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 나중에 나온 시그니도 어택할 수 없다(FAQ 1). 업하면 다시 어택해야 한다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local p=1-tp
    local g=Duel.GetMatchingGroup(Card.IsSigni,p,LOCATION_SZONE,0,nil)
    local chosen={}
    for x in Duel.SelectCards(p,g,0,g:GetCount()):Iter() do chosen[x:GetFieldID()]=true end
    local pick=function(x) return x:IsLocation(LOCATION_SZONE) and chosen[x:GetFieldID()] end
    -- [の間] このターン
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_MUST_ATTACK)
    e1:SetTargetRange(0,LOCATION_SZONE)
    e1:SetTarget(function(e2,x) return x:IsSigni() and pick(x) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
    local e2=Effect.CreateEffect(e:GetHandler())
    e2:SetType(EFFECT_TYPE_FIELD)
    e2:SetCode(EFFECT_CANNOT_ATTACK)
    e2:SetTargetRange(0,LOCATION_SZONE)
    e2:SetTarget(function(e3,x) return x:IsSigni() and not pick(x) end)
    e2:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e2,tp)
  end)
  c:RegisterEffect(e1)
  -- 같은 시그니의 두 번째도, 다른 시그니의 두 번째도(FAQ 4). 이 능력보다 먼저 한 어택도 센다(이 턴 어택 수. 어택은 턴 플레이어만 하므로 상대 턴이면 모두 상대의 어택)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}{C}{C}")
  e2:SetOperation(function(e,tp)
    -- [の間] このターン
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK)
    e1:SetCondition(function(e2,tp2,eg)
      local x=eg:GetFirst()
      return x and x:GetControler()~=tp and x:IsSigni() and Duel.GetAttackCount()>=2
    end)
    e1:SetOperation(function(e2,tp2,eg)
      local x=eg:GetFirst()
      if x and x:IsLocation(LOCATION_SZONE) then Duel.Banish(x) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
