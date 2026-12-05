-- WXDi-P10-007 ミルルン・セツナ
-- 【常】：対戦相手のスペルの使用コストは《無×1》増える。
-- 【起】《ターン１回》《青》シグニ１枚とスペル１枚を捨てる：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ゲーム１回》《青×0》：あなたのデッキの上からカードを１０枚見る。その中からコストの合計が４以下になるようにスペルを２枚までチェックゾーンに置き、残りをデッキに加えてシャッフルする。この方法でチェックゾーンに置いたスペルを好きな順番でコストを支払わずに使用する。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 라이프 버스트는 사용이 아니라 늘지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_REDUCE_COST)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(0,1)
  e1:SetTarget(function(e,x) return x:IsType(TYPE_SPELL) end)
  e1:SetEnaCost("{C}")
  e1:SetValue(-1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{U}")
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    local sig=h:Filter(Card.IsSigni,nil)
    local sp=h:Filter(function(x) return x:IsType(TYPE_SPELL) end,nil)
    if chk==0 then return sig:GetCount()>0 and sp:GetCount()>0 end
    Duel.SetSelectCheck(function(g)
      if g:GetCount()<2 then return true end
      local a,b=g:GetFirst(),nil
      for x in g:Iter() do if x~=a then b=x end end
      return (a:IsSigni() and b:IsType(TYPE_SPELL)) or (b:IsSigni() and a:IsType(TYPE_SPELL))
    end)
    Duel.SendToTrash(Duel.SelectDiscard(tp,2,2,function(x) return x:IsSigni() or x:IsType(TYPE_SPELL) end),REASON_COST+REASON_DISCARD)
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
  -- 늘어난 코스트는 내거나 쓰지 않는다(쓰지 않은 스펠은 체크 존에 남았다가 턴 종료 시 트래시, FAQ 3). 각각 스펠 컷인을 받는다(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,10)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    Duel.SetSelectCheck(function(sg)
      local n=0
      for x in sg:Iter() do n=n+x:GetCostTotal() end
      return n<=4
    end)
    local sg=Duel.SelectCards(tp,g:Filter(function(x) return x:IsType(TYPE_SPELL) and x:GetCostTotal()<=4 end,nil),0,2)
    for x in sg:Iter() do Duel.SendToCheck(x) end
    Duel.SendToDeckShuffle(g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil),tp)
    local left=sg:Filter(function(x) return x:IsLocation(LOCATION_CHECK) end,nil)
    while left:GetCount()>0 do
      local x=left:GetCount()>1 and Duel.SelectCards(tp,left,1,1):GetFirst() or left:GetFirst()
      left=left:Filter(function(y) return y~=x end,nil)
      Duel.UseFree(x,tp)
    end
  end)
  c:RegisterEffect(e3)
end
