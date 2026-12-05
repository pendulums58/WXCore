-- WXDi-P11-058 羅石　ヘソナイト
-- 【自】《相手ターン》《ターン１回》：このシグニが対戦相手の、能力か効果の対象になったとき、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TARGETED)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return rp~=tp and Duel.GetTurnPlayer()~=tp end)
  e1:SetOperation(function(e,tp)
    local en=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if en:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(1-tp,en,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
