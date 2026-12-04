-- WXDi-P06-051 紅将　イモコ
-- 【常】：このシグニのパワーは他のシグニ１体につき＋1000される。（対戦相手の場にあるシグニも参照する）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 장에 나와 있는 시그니만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e) return 1000*Duel.GetMatchingGroup(Card.IsSigni,e:GetHandlerPlayer(),LOCATION_SZONE,LOCATION_SZONE,e:GetHandler()):GetCount() end)
  c:RegisterEffect(e1)
end
