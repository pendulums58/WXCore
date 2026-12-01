-- WXDi-P03-012 ヒラナ＊スタンプ
-- 【出】：対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《無》《無》《無》《無》《無》：対戦相手のターンの場合、このターン、対戦相手は１以上のエナコストを支払えない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 0인 코스트는 낼 수 있다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}{C}{C}{C}{C}")
  e2:SetOperation(function(e,tp)
    if Duel.GetTurnPlayer()==tp then return end
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_ENA_PAY)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
