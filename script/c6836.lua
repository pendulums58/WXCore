-- WXK08-050 轟書　オウイ
-- 【起】《ターン１回》《黒》：あなたのシグニの下にある＜ウェポン＞のシグニ１枚を対象とし、それを手札に加える。
-- 【常】：このカードの上にある＜ウェポン＞のシグニは「【起】《ターン１回》《黒》《黒》：あなたのシグニの下にある＜ウェポン＞のシグニ１枚を対象とし、それを手札に加える。」を得る。
local s,id=GetID()
s.weapon=function(x) return x:IsSigni() and x:IsClass(0,RACE_WEAPON) end
function s.under(tp,f)
  local g=Group.CreateGroup()
  for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
    for u in x:GetUnderGroup():Iter() do if not f or f(u) then g:AddCard(u) end end
  end
  return g
end
-- 【起】: 내 시그니 아래의 ＜ウェポン＞ 1장을 대상으로 하여 패에
function s.salvage(c,desc,cost)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(desc)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetEnaCost(cost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return s.under(tp,s.weapon):GetCount()>0 end
    Duel.SelectTargetGroup(tp,s.under(tp,s.weapon),1,1)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  return e1
end
function s.initial_effect(c)
  c:RegisterEffect(s.salvage(c,aux.Ability(id,0),"{B}"))
  -- [の間] 【常】 이 카드 위의 ＜ウェポン＞가 【起】를 얻는다
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_GRANT)
  e2:SetRange(LOCATION_UNDER)
  e2:SetTargetRange(LOCATION_SZONE,0)
  e2:SetTarget(function(e,x) return x==e:GetHandler():GetHost() and x:IsSigni() and x:IsClass(0,RACE_WEAPON) end)
  e2:SetLabelObject(s.salvage(c,aux.Ability(id,1),"{B}{B}"))
  c:RegisterEffect(e2)
end
