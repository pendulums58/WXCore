-- WX25-P2-080 蒼将　イサミ
-- 【自】：あなたのターン終了時、カードを１枚引く。対戦相手の場に凍結状態のシグニがない場合、手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  -- 늘 뽑고, 동결 시그니가 없으면 버린다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    if Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsFrozen() end,tp,0,LOCATION_SIGNI,nil):GetCount()==0 then aux.Discard(tp,1) end
  end)
  c:RegisterEffect(e1)
end
