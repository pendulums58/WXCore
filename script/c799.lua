-- WXDi-P10-037 幻竜歌姫　オロチ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のエナゾーンにカードが４枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【自】：このシグニがアタックしたとき、対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 처리할 때 다시 센다(2체면 두 번째는 아무 일도 없을 수 있다, FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp) s.burn(tp,4) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp) s.burn(tp,2) end)
  c:RegisterEffect(e2)
end
function s.burn(tp,n)
  local g=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
  if g:GetCount()>=n then Duel.SendToTrash(Duel.SelectCards(1-tp,g,1,1),REASON_EFFECT) end
end
