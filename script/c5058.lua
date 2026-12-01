-- WXDi-P03-011 ヒラナ＊ドッカン
-- 【出】：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】手札を３枚捨てる：対戦相手のパワー5000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《赤》《赤》《赤》《赤》《無》《無》：対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 코스트 없는 맨 위는 강제(FAQ 1)
  for i,v in ipairs({8000,5000,12000}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if i==2 then e1:SetCost(aux.DiscardCost(3)) end
    if i==3 then e1:SetEnaCost("{R}{R}{R}{R}{C}{C}") end
    e1:SetTarget(aux.BanishPowerTarget(v))
    e1:SetOperation(aux.BanishOp)
    c:RegisterEffect(e1)
  end
end
