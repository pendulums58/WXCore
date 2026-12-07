-- WX25-P2-064 羅星　スペースキャット
-- 【自】：あなたのターン終了時、次の対戦相手のターン終了時まで、あなたのすべての＜宇宙＞のシグニのパワーを＋2000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_UCHU),tp,LOCATION_SIGNI,0,nil):Iter() do
      -- [まで] 次の対戦相手のターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(2000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
end
