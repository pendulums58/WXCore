-- WXDi-D03-010 レイ＊無我斬
-- 【出】：カードを２枚引く。対戦相手の手札を２枚見ないで選び、捨てさせる。
local s,id=GetID()
function s.initial_effect(c)
  -- 상대 패가 1장이면 그 1장(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local h=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    local n=math.min(2,h:GetCount())
    if n>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,n,n),REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e1)
end
