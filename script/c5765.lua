-- WXDi-P13-076 翠英　ママ//ディソナ
-- 【常】：あなたの場にいるルリグのレベルの合計が３であるかぎり、このシグニのパワーは＋5000される。
-- 【常】：あなたの場にいるルリグのレベルの合計が７であるかぎり、このシグニのパワーは＋7000される。
local s,id=GetID()
-- 내 장에 있는 루리그(센터·어시스트)의 레벨 합계
function s.sum(tp)
  local n=0
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do n=n+x:GetLevel() end
  return n
end
function s.initial_effect(c)
  for i,v in ipairs{{3,5000},{7,7000}} do
    -- [の間] 【常】
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(function(e) return s.sum(e:GetHandlerPlayer())==v[1] end)
    e1:SetValue(v[2])
    c:RegisterEffect(e1)
  end
end
