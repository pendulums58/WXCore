-- WXK11-002 四炎楚歌
-- このアーツはあなたのセンタールリグがレベル４以上の場合にしか使用できない。
-- 以下の４つを行う。
-- ①対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
-- ②対戦相手のライフクロス１枚をトラッシュに置く。
-- ③対戦相手のエナゾーンからカード１枚を対象とし、それをトラッシュに置く。
-- ④対戦相手のセンタールリグの下にあるカード１枚を対象とし、それをルリグトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    return lc and lc:GetLevel()>=4
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_ENA,1,1,nil)
    local lc=Duel.GetMatchingGroup(nil,1-tp,LOCATION_LRIG,0,nil):GetFirst()
    if lc then Duel.SelectTargetGroup(tp,lc:GetUnderGroup(),1,1) end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets()
    local function each(f) for tc in g:Iter() do if tc:IsRelateToEffect(e) and f(tc) then return tc end end end
    local x=each(function(tc) return tc:IsLocation(LOCATION_SZONE) end)
    if x then Duel.SendToTrash(x,REASON_EFFECT) end
    Duel.SendToTrash(Duel.GetLifetopGroup(1-tp,1),REASON_EFFECT)
    x=each(function(tc) return tc:IsLocation(LOCATION_ENA) end)
    if x then Duel.SendToTrash(x,REASON_EFFECT) end
    x=each(function(tc) return tc:IsLocation(LOCATION_UNDER) end)
    if x then Duel.SendToLrigTrash(x,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
