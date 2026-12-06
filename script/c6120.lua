-- WXEX2-07 輝・花代・伍
-- 【常】：あなたのターンの間、あなたの＜宝石＞のシグニは【ダブルクラッシュ】と「【常】：バニッシュされない。」を得る。
-- 【起】手札から＜鉱石＞のシグニを１枚捨てる：あなたの赤のシグニ１体を対象とし、ターン終了時まで、それは【アサシン】を得る。
-- 【起】《アタックフェイズアイコン》エクシード５：対戦相手のすべてのシグニをバニッシュする。その後、あなたのトラッシュから＜鉱石＞か＜宝石＞のシグニを合計でこの方法でバニッシュしたシグニと同じ枚数まで対象とし、それらを手札に加える。
local s,id=GetID()
s.houseki=aux.ClassFilter(0,RACE_HOUSEKI)
function s.initial_effect(c)
  -- [の間] 【常】 ＜宝石＞인지는 계속 본다(FAQ 2)
  for _,code in ipairs{EFFECT_DOUBLE_CRUSH,EFFECT_NO_MOVE} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(code)
    if code==EFFECT_NO_MOVE then e1:SetValue(NOMOVE_BANISH) end
    e1:SetRange(LOCATION_LRIG)
    e1:SetTargetRange(LOCATION_SZONE,0)
    e1:SetTarget(function(e,x) return s.houseki(x) end)
    e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCost(aux.DiscardCost(1,aux.ClassFilter(0,RACE_KOUSEKI)))
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    -- [まで] 처리할 때만 빨강인지 본다(FAQ 3)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetExceedCost(5)
  e3:SetOperation(function(e,tp)
    local n=Duel.Banish(Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil))
    if n<=0 then return end
    local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and (x:IsClass(0,RACE_KOUSEKI) or x:IsClass(0,RACE_HOUSEKI)) end,tp,LOCATION_TRASH,0,0,n,nil)
    if g:GetCount()>0 then Duel.SendToHand(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
