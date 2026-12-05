-- WXDi-P12-076 アイン＝サンガ//ディソナ
-- 【常】：あなたの場にあるシグニが持つ色が合計３種類以上あるかぎり、このシグニのパワーは＋4000される。
-- 【起】《ダウン》：あなたのエナゾーンから《ディソナアイコン》のシグニ１枚を対象とし、それを場に出す。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 이 시그니도 센다. 무색은 세지 않는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e)
    local bits=0
    for x in Duel.GetMatchingGroup(Card.IsSigni,e:GetHandlerPlayer(),LOCATION_SIGNI,0,nil):Iter() do bits=bits|x:GetColor() end
    local n=0
    for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
    return n>=3
  end)
  e1:SetValue(4000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCost(aux.SelfDownCost)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_ENA,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
end
