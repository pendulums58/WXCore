-- WX25-P1-071 エンジェリック・シールド
-- あなたのセンタールリグ１体を対象とし、次の対戦相手のターン終了時まで、それは「【常】：あなたが【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりに、手札から＜天使＞のシグニを１枚捨てるかあなたのエナゾーンから＜天使＞のシグニ１枚をトラッシュに置いてもよい。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,LOCATION_LRIG,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local lc=Duel.GetFirstTarget()
    if not (lc and lc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで 센터 루리그가 얻는 【常】: 패의 ＜天使＞ 또는 에나의 ＜天使＞
    for _,kind in ipairs{GUARD_COST_ANY_HAND,GUARD_COST_ENA_ALT} do
      local g=Effect.CreateEffect(lc)
      g:SetType(EFFECT_TYPE_FIELD)
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EFFECT_GUARD_COST)
      g:SetLabel(kind)
      g:SetValue(1)
      g:SetRange(LOCATION_LRIG)
      g:SetTargetRange(1,0)
      g:SetTarget(function(e2,x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end)
      g:SetReset(RESET_PHASE+PHASE_END,2)
      lc:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    Duel.SendToHand(tc)
  end)
  c:RegisterEffect(lb)
end
