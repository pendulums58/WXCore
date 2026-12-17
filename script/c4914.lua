-- WXDi-P01-013 レイ＊絶対零度
-- 【出】：対戦相手のシグニ１体を対象とし、それをデッキの一番上か一番下に置く。それがレベル２以下のシグニの場合、対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 위·아래는 발동한 쪽이 고른다. 옮겨지지 않았어도 레벨 2 이하면 버리게 한다(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local low=tc:GetLevel()<=2
    if Duel.SelectOption(tp,tc,aux.STR.DECK_TOP,aux.STR.DECK_BOTTOM)==0 then Duel.SendToDeckPosition(tc,1) else Duel.SendToDeckBottom(tc,false) end
    if low then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e1)
end
