-- WXEX2-41 羅原理姫　Ｗ
-- 【出】：あなたのトラッシュからそれぞれ名前の異なる＜原子＞のシグニを１５枚までこのシグニの下に置く。
-- 【起】《ターン２回》《アタックフェイズアイコン》このシグニの下からカード３枚をトラッシュに置く：対戦相手は手札を１枚捨てる。
-- 【起】《アタックフェイズアイコン》このシグニの下からカード６枚をトラッシュに置く：対戦相手のシグニ１体を対象とし、それをトラッシュに置く。
-- ライフバースト：対戦相手のすべてのシグニをダウンし凍結する。
local s,id=GetID()
s.genshi=aux.ClassFilter(0,RACE_GENSHI)
function s.under_cost(n)
  return function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=e:GetHandler():GetUnderGroup()
    if chk==0 then return g:GetCount()>=n end
    Duel.SendToTrash(Duel.SelectCards(tp,g,n,n),REASON_COST)
  end
end
function s.initial_effect(c)
  -- 1장만이어도 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    Duel.SetSelectCheck(function(g)
      local list={}
      for x in g:Iter() do
        for _,y in ipairs(list) do if x:IsSameName(y) then return false end end
        list[#list+1]=x
      end
      return true
    end)
    local g=Duel.SelectCards(tp,aux.OnePerName(Duel.GetMatchingGroup(s.genshi,tp,LOCATION_TRASH,0,nil)),0,15)
    if g:GetCount()>0 then Duel.PutUnder(h,g) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetTiming(TIMING_ATTACK)
  e2:SetCountLimit(2)
  e2:SetCost(s.under_cost(3))
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetCost(s.under_cost(6))
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do
      Duel.Down(x)
      Duel.Freeze(x)
    end
  end)
  c:RegisterEffect(e9)
end
