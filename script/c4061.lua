-- WX25-P2-101 羅星　コルンバ
-- 【出】手札から＜宇宙＞のシグニを１枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。このコストでレベル１のシグニを捨てた場合、代わりにターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local uchu=aux.ClassFilter(0,RACE_UCHU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 버린 카드의 레벨을 label에(1이면 －5000)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(uchu,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    local x=Duel.SelectDiscard(tp,1,1,uchu):GetFirst()
    e:SetLabel(x and x:GetLevel()==1 and 1 or 0)
    Duel.SendToTrash(x,REASON_COST+REASON_DISCARD)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,e:GetLabel()==1 and -5000 or -3000) end
  end)
  c:RegisterEffect(e1)
end
