-- WXDi-P00-057 開闢の打刻
-- 対戦相手のパワー１３０００以下のシグニ１体を対象とし、それをバニッシュする。
-- ライフバースト：対戦相手のパワー１３０００以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 대상이 떠나면 다시 고르지 않는다. 처리할 때 13000을 넘으면 바니시하지 않는다(FAQ 1·2)
  for _,t in ipairs({EFFECT_TYPE_ACTIVATE,EFFECT_TYPE_LIFEBURST}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(t)
    if t==EFFECT_TYPE_ACTIVATE then e1:SetDescription(aux.Ability(id,0)) end
    e1:SetTarget(aux.BanishPowerTarget(13000))
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) and tc:GetPower()<=aux.BanishPowerLimit(e,13000) then Duel.Banish(tc) end
    end)
    c:RegisterEffect(e1)
  end
end
