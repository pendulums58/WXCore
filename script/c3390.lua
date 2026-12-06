-- WX24-P1-051 小装　ラウンド
-- 【自】：このシグニがアタックしたとき、次の対戦相手のターン終了時まで、このシグニのパワーを＋7000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 배틀 전에 올라 10000으로 배틀(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] 次の対戦相手のターン終了時まで(내 턴 → 엔드 2번)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(7000)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e1)
end
