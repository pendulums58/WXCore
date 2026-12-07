-- WX25-P3-051 レイラ・ザ・トルネード
-- 【出】：このターン、あなたは対戦相手のパワー15000以下のシグニによってダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  -- 【ランサー】 크러시는 데미지가 아니라 막지 못한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- [の間] 「このターン」 데미지를 줄 때의 파워
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() and x:GetControler()~=tp and x:GetPower()<=15000 end)
    e1:SetValue(aux.DAMAGE.SIGNI)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
