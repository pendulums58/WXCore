-- WXDi-P13-064 幻竜　キリン//ディソナ
-- 【自】：あなたのターン終了時、あなたの場に他の《ディソナアイコン》のシグニがあり対戦相手のエナゾーンにカードが４枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 2체면 각각 트리거하고, 조건은 발동할 때 다시 본다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TURN_END)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SIGNI,0,nil):GetCount()==0 then return end
    local ena=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
    if ena:GetCount()>=4 then Duel.SendToTrash(Duel.SelectCards(1-tp,ena,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
