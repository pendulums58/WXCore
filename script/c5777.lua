-- WXDi-P13-089 夢限//ディソナ
-- 【常】：【マルチエナ】
-- 【自】《ターン１回》：対戦相手のターンの間、このシグニが対戦相手のシグニの、能力か効果の対象になったとき、そのシグニが場にある場合、そのシグニをゲームから除外する。
-- 【起】手札とエナゾーンとトラッシュにある《夢限//ディソナ》を１枚ずつゲームから除外する：対戦相手のシグニ１体を対象とし、それをゲームから除外する。（この能力はこのシグニが場にある場合にしか使用できない）
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 【マルチエナ】(에나 존에서만, 용어집: マルチエナ)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_MULTI_ENA)
  e1:SetRange(LOCATION_ENA)
  c:RegisterEffect(e1)
  -- 대상이 된 시점에 트리거한다. 그 뒤 장을 떠나거나 능력을 잃어도 발동한다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TARGETED)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    local src=re and re:GetHandler()
    return Duel.GetTurnPlayer()~=tp and rp~=tp and eg:IsContains(e:GetHandler()) and src~=nil and src:IsSigni()
  end)
  e2:SetOperation(function(e,tp,eg,ep,ev,re)
    local src=re and re:GetHandler()
    if src and src:IsLocation(LOCATION_SZONE) then Duel.Exclude(src) end
  end)
  c:RegisterEffect(e2)
  -- 이 시그니가 장에 있을 때만. 코스트: 패·에나·트래시의 《夢限//ディソナ》를 1장씩 제외
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local f=function(x) return x:IsCardName(5777) end
    local gs={}
    for _,loc in ipairs{LOCATION_HAND,LOCATION_ENA,LOCATION_TRASH} do gs[#gs+1]=Duel.GetMatchingGroup(f,tp,loc,0,nil) end
    if chk==0 then return gs[1]:GetCount()>0 and gs[2]:GetCount()>0 and gs[3]:GetCount()>0 end
    for _,g in ipairs(gs) do Duel.Exclude(Duel.SelectCards(tp,g,1,1),REASON_COST) end
  end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Exclude(tc) end
  end)
  c:RegisterEffect(e3)
end
