-- SPDi37-10 守破離
-- 対戦相手のルリグとシグニを合計２体まで対象とし、このターン、それらがそれぞれ次にアタックしたとき、そのアタックを無効にする。
local s,id=GetID()
local function lrig_or_signi(x) return x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,lrig_or_signi,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    -- [の間] このターン、それぞれ次に
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        local fid,done=x:GetFieldID(),false
        local d=Effect.CreateEffect(e:GetHandler())
        d:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
        d:SetDescription(aux.Ability(id,0))
        d:SetCode(EVENT_ATTACK)
        d:SetCondition(function(e2,tp2,eg) return not done and eg:GetFirst():GetFieldID()==fid end)
        d:SetOperation(function() done=true Duel.NegateAttack() end)
        d:SetReset(RESET_PHASE+PHASE_END)
        Duel.RegisterEffect(d,tp)
      end
    end
  end)
  c:RegisterEffect(e1)
end
