-- WXDi-P09-031 ドーナ『エスケープ！』
-- 【出】手札を２枚捨てる：このターン、シグニアタックステップをスキップする。
-- （【出】能力の：の左側はコストである。コストを支払わず発動しないことを選んでもよい）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(2))
  e1:SetOperation(function(e,tp)
    -- [の間] このターン(턴 플레이어의 시그니 어택 스텝)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_SKIP_PHASE)
    e1:SetValue(STEP_SIGNI_ATTACK)
    e1:SetTargetRange(1,1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
