-- WX24-D3-05 クール・スラップ
-- 対戦相手のシグニ１体を対象とし、それをデッキの一番下に置く。対戦相手の手札を１枚見ないで選び、捨てさせる。
local s,id=GetID()
local function random_discard(tp)
  local h=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
  if h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,h,1,1),REASON_EFFECT+REASON_DISCARD) end
end
function s.initial_effect(c)
  -- 대상이 없어도 뒷부분은 한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
    random_discard(tp)
  end)
  c:RegisterEffect(e1)
end
