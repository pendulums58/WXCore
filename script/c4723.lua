-- WXDi-D02-20 コード２４３４　勇気ちひろ
-- 【常】：あなたの場に＜バーチャル＞のシグニが３体以上あるかぎり、このシグニのパワーは＋５０００される。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 자신도 센다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_VIRTUAL),e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):GetCount()>=3 end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
end
