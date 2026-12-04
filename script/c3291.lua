-- WXDi-P07-063 中装　バルディッシュ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にレベル３のシグニが２体以上ある場合、《赤》《赤》を支払ってもよい。そうした場合、ターン終了時まで、このシグニは「【自】：このシグニがアタックしたとき、対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 조건은 발동할 때만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:GetLevel()==3 end,tp,LOCATION_SZONE,0,nil):GetCount()>=2
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (Duel.CanPayEna(tp,"{R}{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}{R}")) or not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetTarget(aux.BanishPowerTarget(12000))
    g:SetOperation(aux.BanishOp)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
end
