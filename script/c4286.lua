-- WX26-P1-014 ドーナ　SUNNY
-- 【自】：あなたのアタックフェイズ開始時、あなたの＜怪異＞のシグニ１体を対象とし、手札を１枚捨て《白》を支払ってもよい。そうした場合、ターン終了時まで、それは【アサシン】を得る。
-- 【起】《ゲーム１回》エスケープ《白×0》：次の対戦相手のターンの間、あなたは対戦相手のルリグによってダメージを受けず、あなたの手札は対戦相手の効果によってトラッシュに移動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_KAII),tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.CanPayEna(tp,"{W}") then return end
    if not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)>0 and Duel.PayEna(tp,"{W}") and tc and tc:IsLocation(LOCATION_SZONE) then
      aux.GrantKeyword(e,tc,EFFECT_ASSASSIN)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local cond=function(e2) return Duel.GetTurnPlayer()==1-tp end
    -- [の間] 次の対戦相手のターンの間、対戦相手のルリグによってダメージを受けない
    local d=Effect.CreateEffect(h)
    d:SetType(EFFECT_TYPE_FIELD)
    d:SetCode(EFFECT_NO_DAMAGE)
    d:SetTargetRange(1,0)
    d:SetCondition(cond)
    d:SetValue(aux.DAMAGE.OPP_LRIG)
    d:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(d,tp)
    -- [の間] 次の対戦相手のターンの間、手札は対戦相手の効果によってトラッシュに移動しない
    local nm=Effect.CreateEffect(h)
    nm:SetType(EFFECT_TYPE_FIELD)
    nm:SetCode(EFFECT_NO_MOVE)
    nm:SetTargetRange(LOCATION_HAND,0)
    nm:SetCondition(cond)
    nm:SetValue(function(e2,card,to_loc,reason,rp)
      return (to_loc&LOCATION_TRASH)~=0 and (reason&REASON_EFFECT)~=0 and rp~=e2:GetOwnerPlayer()
    end)
    nm:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(nm,tp)
  end)
  c:RegisterEffect(e2)
end
