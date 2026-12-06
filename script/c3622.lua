-- WX24-P4-040 ミルルン☆スティール
-- 【出】：カードを２枚引く。
-- 【出】：対戦相手の手札を見て１枚選び、捨てさせる。そのカードがコストの合計が１以下のスペルの場合、対戦相手のトラッシュからそのスペルをコストを支払わずに使用してもよい。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,2) end)
  c:RegisterEffect(e1)
  -- 쓴 뒤에는 상대 트래시로(FAQ 1). 【スペルカットイン】은 쓸 수 있다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
    if h:GetCount()==0 then return end
    Duel.ConfirmCards(tp,h)
    local x=Duel.SelectCards(tp,h,1,1):GetFirst()
    if not x then return end
    Duel.SendToTrash(x,REASON_EFFECT+REASON_DISCARD)
    if x:IsLocation(LOCATION_TRASH) and x:IsType(TYPE_SPELL) and x:GetCostTotal()<=1 and Duel.SelectYesNo(tp) then Duel.UseFree(x,tp) end
  end)
  c:RegisterEffect(e2)
end
