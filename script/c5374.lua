-- WXDi-P07-057 幻白水　ウナ
-- 【常】：対戦相手のアタックフェイズの間、あなたの手札が４枚以上あるかぎり、このシグニは【シャドウ】を得る。（このシグニは対戦相手によって対象にされない）
-- 【出】《コインアイコン》《コインアイコン》：カードを１枚引く。
-- ライフバースト：ターン終了時まで、対戦相手のすべてのシグニは能力を失う。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local p=e:GetHandlerPlayer()
    return Duel.GetTurnPlayer()~=p and Duel.GetPhase()==PHASE_ATTACK and Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=4
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCoinCost(2)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
  -- [まで] 그때 장에 있는 시그니만(FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e3)
end
