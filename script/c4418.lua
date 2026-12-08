-- WX26-P2-047 ?????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    -- [??] ??????????????????????????????????
    local me=Effect.CreateEffect(e:GetHandler())
    me:SetType(EFFECT_TYPE_FIELD)
    me:SetCode(EFFECT_MULTI_ENA)
    me:SetTargetRange(LOCATION_ENA,0)
    Duel.RegisterEffect(me,tp)
    Duel.PlaceLimitUpper(tp)
  end)
  c:RegisterEffect(e1)
end
