-- WXDi-P00-066 BLUE OPENER
-- 対戦相手のレベル２以下のシグニ１体を対象とし、それをデッキの一番下に置く。
-- ライフバースト：対戦相手のレベル２以下のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 떠나면 다시 고르지 않는다(FAQ 1)
  for _,t in ipairs({EFFECT_TYPE_ACTIVATE,EFFECT_TYPE_LIFEBURST}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(t)
    if t==EFFECT_TYPE_ACTIVATE then e1:SetDescription(aux.Ability(id,0)) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=2 end,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
    end)
    c:RegisterEffect(e1)
  end
end
