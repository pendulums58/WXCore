-- SPDi37-07 ネオバロック・ディフェンス
-- 対戦相手のルリグとシグニを合計２体まで対象とし、ターン終了時まで、それらは「【常】：アタックできない。」を得る。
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
  e1:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        -- [まで] ターン終了時まで
        local g=Effect.CreateEffect(e:GetHandler())
        g:SetType(EFFECT_TYPE_SINGLE)
        g:SetCode(EFFECT_CANNOT_ATTACK)
        g:SetReset(RESET_PHASE+PHASE_END)
        x:GrantEffect(g)
      end
    end
  end)
  c:RegisterEffect(e1)
end
