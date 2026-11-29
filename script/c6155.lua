-- WXEX2-42 超罠　トリクアー
-- 【自】：このシグニがアタックしたとき、あなたの＜トリック＞のシグニ１体を対象とし、それの《トラップアイコン》を発動させる。（そのシグニは場に留まる）
-- 【出】《青》：このシグニをチアガールにする。
-- 【トラップアイコン】：手札から＜トリック＞のシグニを１枚捨ててもよい。その後、この方法で捨てたシグニと同じレベルの対戦相手のシグニ１体を対象とし、それをデッキの一番上に置く。
-- ライフバースト：手札を１枚捨てる。対象の対戦相手のシグニ１体をデッキの一番上に置く。
local s,id=GetID()
s.trick=aux.ClassFilter(0,RACE_TRICK)
function s.trapop(e,tp)
  local d=Duel.SelectDiscard(tp,0,1,s.trick)
  if d:GetCount()==0 then return end
  local lv=d:GetFirst():GetLevel()
  Duel.SendToTrash(d,REASON_EFFECT+REASON_DISCARD)
  local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==lv end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
  if tc then Duel.SendToDeckPosition(tc,1) end
end
function s.initial_effect(c)
  -- 장에 시그니로 나와 있는 ＜トリック＞(FAQ 3). 자신도 된다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return s.trick(x) and x:HasTrapIcon() end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.FireTrapIcon(tc) end
  end)
  c:RegisterEffect(e1)
  aux.AddCheer(c,aux.Ability(id,1),"{U}")
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_TRAP)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetOperation(s.trapop)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    aux.Discard(tp,1)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckPosition(tc,1) end
  end)
  c:RegisterEffect(e9)
end
