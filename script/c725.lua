-- WXDi-P12-070 コードアンチ　マドカ//ディソナ
-- 【自】：あなたのターン終了時、このシグニがアップ状態の場合、あなたのデッキの一番上を公開する。そのカードが《ディソナアイコン》の場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SZONE) and h:IsUp()) then return end
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and x:IsSetCard(SET_DISSONA) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
