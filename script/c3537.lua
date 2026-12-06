-- WX24-P3-044 エルドラ！クロス・ライフ・クロス！
-- 【出】ライフクロス１枚を手札に加える：あなたの手札からカードを１枚ライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 손에 넣는 라이프는 상대에게 보이지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetLifetopGroup(tp,1)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToHand(g)
  end)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()>0 then Duel.SendToLife(Duel.SelectCards(tp,h,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
