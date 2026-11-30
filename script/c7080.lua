-- WXK11-009 アイスフレイム・ショット
-- 以下の３つを行う。
-- ①対戦相手のセンタールリグ１体を対象とし、それをダウンする。
-- ②対戦相手のシグニ１体を対象とし、《赤》《赤》を支払ってもよい。そうした場合、それをバニッシュする。
-- ③対戦相手のセンタールリグ１体を対象とし、《青》を支払ってもよい。そうした場合、それを凍結する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- ①③의 센터 루리그는 같은 카드(대상 하나로)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local function pick(f) for tc in Duel.GetTargets():Iter() do if tc:IsRelateToEffect(e) and f(tc) then return tc end end end
    local function pay(cost) return Duel.CanPayEna(tp,cost) and Duel.SelectYesNo(tp) and Duel.PayEna(tp,cost) end
    -- 순서는 ①②③(FAQ 1)
    local lc=pick(function(tc) return tc:IsLocation(LOCATION_LRIG) end)
    if lc then Duel.Down(lc) end
    local x=pick(function(tc) return tc:IsLocation(LOCATION_SZONE) end)
    if x and pay("{R}{R}") then Duel.Banish(x) end
    if lc and pay("{U}") then Duel.Freeze(lc) end
  end)
  c:RegisterEffect(e1)
end
