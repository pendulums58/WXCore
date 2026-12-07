-- WX25-P2-092 翠将　カメハメハ
-- 【常】：あなたのエナゾーンに＜武勇＞のシグニがあるかぎり、このシグニのパワーは＋5000される。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_BUYU),e:GetHandlerPlayer(),LOCATION_ENA,0,nil):GetCount()>0 end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
end
