-- WXEX2-65 羅原　Ｓｃ
-- 【常】：あなたのトラッシュに＜原子＞のシグニが７種類以上あるかぎり、このシグニのパワーは＋5000される。
-- 【自】：このシグニがアタックしたとき、対戦相手は手札を１枚捨てる。
-- 【出】《青》：このシグニをチアガールにする。
local s,id=GetID()
function s.names(tp)
  local list={}
  for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_GENSHI),tp,LOCATION_TRASH,0,nil):Iter() do
    local dup=false
    for _,y in ipairs(list) do if x:IsSameName(y) then dup=true break end end
    if not dup then list[#list+1]=x end
  end
  return #list
end
function s.initial_effect(c)
  -- [の間] 【常】 이름이 다른 것만 센다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.names(e:GetHandlerPlayer())>=7 end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e2)
  aux.AddCheer(c,aux.Ability(id,2),"{U}")
end
