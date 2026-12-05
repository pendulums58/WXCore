-- WXDi-P12-049 羅星姫　タマゴ//ディソナ
-- 【自】：このシグニがアタックしたとき、手札を１枚捨ててもよい。そうした場合、カードを２枚引く。
-- 【起】アップ状態のルリグ２体をダウンする：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if aux.Discard(tp,1)>0 then Duel.Draw(tp,2) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsUp,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if chk==0 then return g:GetCount()>=2 end
    Duel.Down(Duel.SelectCards(tp,g,2,2),REASON_COST)
  end)
  e2:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e2)
end
