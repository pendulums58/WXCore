-- WXDi-P15-067 INSPIRATION
-- カードを２枚引く。あなたの手札から＜解放派＞のシグニ１枚をあなたの＜解放派＞のシグニ１体の下に置いてもよい。
-- ライフバースト：対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
s.kai=aux.ClassFilter(SYS_KAIHOUHA,0)  -- ＜解放派＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local hosts=Duel.GetMatchingGroup(s.kai,tp,LOCATION_SIGNI,0,nil)
    local hand=Duel.GetMatchingGroup(s.kai,tp,LOCATION_HAND,0,nil)
    if hosts:GetCount()==0 or hand:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local x=Duel.SelectCards(tp,hand,1,1):GetFirst()
    local h=Duel.SelectCards(tp,hosts,1,1):GetFirst()
    if x and h then Duel.PutUnder(h,x) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e2:SetOperation(function(e)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.Down(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
