-- WXDi-P03-073 翠将　ゴツトツコツ
-- 【自】：このシグニが場からエナゾーンに置かれたとき、あなたのエナゾーンにあるカードが２枚以下の場合、【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- 바니시로 에나에 가도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_ENA)
  e1:SetCondition(function(e,tp)
    return e:GetHandler():IsPreviousLocation(LOCATION_SZONE) and Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()<=2
  end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):GetCount()<=2 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
end
