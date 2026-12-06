-- WX24-P3-045 アン - 扇ギ
-- 【出】：対戦相手のシグニを２体まで対象とし、このターン、それらがそれぞれ次にアタックしたとき、そのアタックを無効にする。
-- 【出】《無》《無》《無》《無》：対戦相手のシグニ１体を対象とし、このターン、次にそれがアタックしたとき、そのアタックを無効にする。
local s,id=GetID()
-- [の間] 「このターン、次に」: 그 시그니(같은 객체)의 다음 어택 한 번. 둘 다 걸려도 같은 어택에 같이 발동해 1번만 막는다(FAQ 1)
local function negate_next(e,tp,x)
  local fid,done=x:GetFieldID(),false
  local e1=Effect.CreateEffect(e:GetHandler())
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Stringid(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e2,tp2,eg) local a=eg:GetFirst() return not done and a and a:GetFieldID()==fid end)
  e1:SetOperation(function() done=true Duel.NegateAttack() end)
  e1:SetReset(RESET_PHASE+PHASE_END)
  Duel.RegisterEffect(e1,tp)
end
function s.initial_effect(c)
  for i=0,1 do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i))
    e1:SetCode(EVENT_ON_PLAY)
    if i==1 then e1:SetEnaCost("{C}{C}{C}{C}") end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,i==0 and 0 or 1,i==0 and 2 or 1,nil)
    end)
    e1:SetOperation(function(e,tp)
      for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then negate_next(e,tp,x) end end
    end)
    c:RegisterEffect(e1)
  end
end
