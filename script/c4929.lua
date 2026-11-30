-- WXDi-P01-028 マドカ//ブレイク
-- 【出】：対戦相手のシグニ１体を対象とする。対戦相手は手札を２枚捨てないかぎり、それをデッキの一番下に置く。
-- 【出】《青》《無》《無》：対戦相手のシグニ１体を対象とする。対戦相手は手札を２枚捨てないかぎり、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  for i,cost in ipairs({false,"{U}{C}{C}"}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost then e1:SetEnaCost(cost) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    -- 패가 1장 이하면 버릴 수 없어 덱 아래로(FAQ 1)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e)) then return end
      if Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()>=2 and Duel.SelectYesNo(1-tp) then
        Duel.SendToTrash(Duel.SelectDiscard(1-tp,2,2),REASON_EFFECT+REASON_DISCARD)
      else
        Duel.SendToDeckBottom(tc,false)
      end
    end)
    c:RegisterEffect(e1)
  end
end
