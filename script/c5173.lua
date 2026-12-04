-- WXDi-P04-067 蒼美　パレット団
-- 【自】：あなたのアタックフェイズ開始時、各プレイヤーはカードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    Duel.Draw(1-tp,1)
  end)
  c:RegisterEffect(e1)
end
