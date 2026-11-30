-- WXDi-P00-072 奏創
-- 対戦相手のシグニ１体を対象とし、それをエナゾーンに置く。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 떠나면 다시 고르지 않는다. 바니시가 아니라 「バニッシュされない」로 막을 수 없다(FAQ 1·2)
  for _,t in ipairs({EFFECT_TYPE_ACTIVATE,EFFECT_TYPE_LIFEBURST}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(t)
    if t==EFFECT_TYPE_ACTIVATE then e1:SetDescription(aux.Ability(id,0)) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
    end)
    c:RegisterEffect(e1)
  end
end
