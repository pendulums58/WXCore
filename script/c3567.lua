-- WX24-P3-079 SEA　SPRAY
-- カードを３枚引く。あなたは手札から＜水獣＞のシグニを１枚捨てないかぎり手札を２枚捨てる。
-- ライフバースト：対戦相手のシグニを２体まで対象とし、それらをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local f=aux.ClassFilter(0,RACE_SUIJU)
    if Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectOption(tp,aux.STR.DISCARD_SUIJU,aux.STR.DISCARD2)==0 then
      Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,f),REASON_EFFECT+REASON_DISCARD)
    else
      aux.Discard(tp,2)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  e2:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do if x:IsRelateToEffect(e) then Duel.Down(x) end end
  end)
  c:RegisterEffect(e2)
end
