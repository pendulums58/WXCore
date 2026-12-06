-- WXDi-P13-063 幻怪　チュパサブロウ//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが《ディソナアイコン》の場合、対戦相手のパワー2000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
-- 「あなたの場にあるすべてのシグニが《ディソナアイコン》」(aux.AllDissona): 이 시그니 혼자여도(FAQ 1)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and aux.AllDissona(tp) end)
  e1:SetTarget(aux.BanishPowerTarget(2000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
end
