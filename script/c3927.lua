-- WX25-P1-070 聖天　オク
-- 【自】：あなたのターン終了時、次の対戦相手のターン終了時まで、あなたのすべてのシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  local t1=Effect.CreateEffect(c)
  t1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  t1:SetDescription(aux.Ability(id,0))
  t1:SetCode(EVENT_TURN_END)
  t1:SetRange(LOCATION_SIGNI)
  t1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  t1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      -- [まで] 次の対戦相手のターン終了時まで
      aux.AddPower(e,x,3000):SetReset(RESET_PHASE+PHASE_END,2)
    end
  end)
  c:RegisterEffect(t1)
end
