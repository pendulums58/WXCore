-- WX25-CP1-026 隠されし遺産を求めて
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のルリグかシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- ②対戦相手のルリグとシグニを合計２体まで対象とし、あなたのエナゾーンから＜ブルアカ＞のカード２枚をトラッシュに置いてもよい。そうした場合、ターン終了時まで、それらは「【常】：アタックできない。」を得る。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
local function ena_pay(tp,n)
  local g=Duel.GetMatchingGroup(ba,tp,LOCATION_ENA,0,nil)
  if g:GetCount()<n or not Duel.SelectYesNo(tp) then return false end
  return Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_EFFECT)==n
end
local function lrig_or_signi(x) return x:IsSigni() or x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,lrig_or_signi,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil) else Duel.SelectTarget(tp,lrig_or_signi,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,0,2,nil) end
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()==0 then return end
    -- ②는 대상을 고른 뒤 에나에서 낼지 정한다. 둘 다 시그니여도 된다(FAQ)
    if e:GetLabel()==1 and not ena_pay(tp,2) then return end
    g=g:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    for x in g:Iter() do aux.GrantKeyword(e,x,EFFECT_CANNOT_ATTACK) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
