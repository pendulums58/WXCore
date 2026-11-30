-- WXEX2-25 救解の冥者　ハナレ
-- 【自】《ターン１回》：対戦相手のシグニ１体が対戦相手の効果によって場に出たとき、対戦相手が手札を１枚捨てないかぎり、そのシグニを場からトラッシュに置く。
-- 【起】《ターン１回》《黒》：あなたのトラッシュからそれぞれレベルの異なる＜毒牙＞のシグニを３枚まで対象とし、それらを場に出す。
-- 【起】《アタックフェイズアイコン》《コインアイコン》：対戦相手のセンタールリグ１体を対象とし、ターン終了時まで、それは「【常】：このルリグより低いレベルを持つあなたのシグニのパワーを－8000する。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 처음 효과로 나온 시그니에 반드시(FAQ 1). 2체가 같이 나오면 고른 하나만(FAQ 6). 패가 없으면 트래시(FAQ 5)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    return r&REASON_EFFECT~=0 and rp==1-tp and eg:Filter(function(x) return x:IsSigni() and x:GetControler()==1-tp end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp,eg)
    local g=eg:Filter(function(w) return w:IsSigni() and w:GetControler()==1-tp end,nil)
    if g:GetCount()==0 then return end
    local x=g:GetCount()==1 and g:GetFirst() or Duel.SelectCards(tp,g,1,1):GetFirst()
    -- 「効果を受けない」면 버리지 않아도 남는다(FAQ 3)
    local d=Duel.SelectDiscard(1-tp,0,1)
    if d:GetCount()>0 then
      Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD)
    elseif x:IsLocation(LOCATION_SZONE) then
      Duel.SendToTrash(x,REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
  -- 1장만 내도 된다(FAQ 7). 코스트로 버린 카드도(FAQ 8)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetSelectCheck(aux.DistinctLevels)
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_DOKUGA),tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.PutOnField(x,tp) end
    end
  end)
  c:RegisterEffect(e2)
  -- 겹쳐 쓸 수 있다(FAQ 9). －는 상대 루리그가 얻은 능력에서 나온다(FAQ 10)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCoinCost(1)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [の間] ターン終了時まで 「【常】：このルリグより低いレベルを持つあなたのシグニのパワーを－8000する」
    local g=Effect.CreateEffect(tc)
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetCode(EFFECT_UPDATE_POWER)
    g:SetRange(LOCATION_LRIG)
    g:SetTargetRange(LOCATION_SZONE,0)
    g:SetTarget(function(ef,x) return x:IsSigni() and x:GetLevel()<ef:GetHandler():GetLevel() end)
    g:SetValue(-8000)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:RegisterEffect(g)
  end)
  c:RegisterEffect(e3)
end
