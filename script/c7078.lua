-- WXK11-007 クトゥル・ヘイル
-- 以下の３つを行う。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- ②対戦相手のセンタールリグ１体を対象とし、《白》を支払ってもよい。そうした場合、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- ③あなたのトラッシュからシグニ１枚を対象とし、《黒》《黒》を支払ってもよい。そうした場合、それを場に出す。それの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 대상은 사용 코스트를 낸 뒤 모두 고르고, ②③의 에나는 처리 중에 낸다(FAQ 2). 순서는 ①②③(FAQ 1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local function pick(f) for tc in Duel.GetTargets():Iter() do if tc:IsRelateToEffect(e) and f(tc) then return tc end end end
    local function pay(cost) return Duel.CanPayEna(tp,cost) and Duel.SelectYesNo(tp) and Duel.PayEna(tp,cost) end
    -- [まで] ターン終了時まで
    local x=pick(function(tc) return tc:IsLocation(LOCATION_SZONE) end)
    if x then aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end
    x=pick(function(tc) return tc:IsLocation(LOCATION_LRIG) end)
    if x and pay("{W}") then aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end
    x=pick(function(tc) return tc:IsLocation(LOCATION_TRASH) end)
    if x and pay("{B}{B}") and x:IsLocation(LOCATION_TRASH) then Duel.PutOnField(x,tp,true) end
  end)
  c:RegisterEffect(e1)
end
