-- WXDi-P09-070 翠天　カスガノカミ
-- 【常】：あなたのエナゾーンにあるカードが持つ色が合計２種類以上あるかぎり、このシグニのパワーは＋4000される。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 무색은 세지 않는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local bits=0
    for x in Duel.GetMatchingGroup(nil,e:GetHandlerPlayer(),LOCATION_ENA,0,nil):Iter() do bits=bits|x:GetColor() end
    local n=0
    for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
    return n>=2
  end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
end
