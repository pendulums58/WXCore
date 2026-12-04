-- WXDi-P04-053 紅将　ガラシャ
-- 【常】：あなたのルリグトラッシュにカードがあるかぎり、このシグニのパワーは＋4000される。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 피스는 게임에서 제외되므로 세지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_LTRASH,0,nil):GetCount()>0 end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
end
