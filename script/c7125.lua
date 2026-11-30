-- WXK11-054 中装　アダマスフィア
-- 【自】：あなたが手札を１枚捨てたとき、ターン終了時まで、あなたのすべての赤のシグニのパワーを＋2000する。
-- 【出】《赤》手札を１枚捨てる：対戦相手のパワー7000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 코스트로 버려도 발동한다(FAQ 1). 1장마다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local x=eg:GetFirst()
    return x:GetOwner()==tp and x:IsPreviousLocation(LOCATION_HAND) and r&REASON_DISCARD~=0
  end)
  e1:SetOperation(function(e,tp)
    -- [まで] 지금 있는 빨강 시그니
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,nil):Iter() do aux.AddPower(e,x,2000) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}")
  e2:SetCost(aux.DiscardCost(1))
  e2:SetTarget(aux.BanishPowerTarget(7000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
