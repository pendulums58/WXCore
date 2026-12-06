-- WXDi-P13-073 蒼天　ユバンダ//ディソナ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが《ディソナアイコン》の場合、カードを１枚引く。
local s,id=GetID()
-- 「あなたの場にあるすべてのシグニが《ディソナアイコン》」: 1체 이상, 모두
function s.all(tp)
  local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
  return g:GetCount()>0 and g:Filter(function(x) return not x:IsSetCard(SET_DISSONA) end,nil):GetCount()==0
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and s.all(tp) end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end
