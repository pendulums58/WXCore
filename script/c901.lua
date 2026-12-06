-- WX24-P3-059 羅星　ブーテス
-- 【自】：あなたのターン終了時、あなたのデッキの一番上を公開する。その後、そのカードがレベル１のシグニの場合、あなたの＜宇宙＞のシグニを２体まで対象とし、次の対戦相手のターン終了時まで、それらのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 공개한 카드는 덱 맨 위에 그대로(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if not (x and x:IsSigni() and x:GetLevel()==1) then return end
    for y in Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_UCHU),tp,LOCATION_SIGNI,0,0,2,nil):Iter() do
      -- [まで] 次の対戦相手のターン終了時まで(내 턴 끝 → 엔드 2번)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(4000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      y:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
end
