-- WXDi-P09-052 中罠　ゆかゆか//メモリア
-- 【自】：あなたのアタックフェイズ開始時、対戦相手が《無》を支払わないかぎり、ターン終了時まで、対戦相手のすべてのシグニは能力を失う。
-- ライフバースト：ターン終了時まで、対戦相手のすべてのシグニは能力を失う。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 그때 장에 있는 시그니만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local p=1-tp
    if Duel.CanPayEna(p,"{C}") and Duel.SelectYesNo(p) and Duel.PayEna(p,"{C}") then return end
    s.lose(e,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    s.lose(e,tp)
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
-- [まで] ターン終了時まで
function s.lose(e,tp)
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    x:RegisterEffect(e1)
  end
end
