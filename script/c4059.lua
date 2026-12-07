-- WX25-P2-098 幻蟲　イナゴ
-- 【出】手札から＜凶蟲＞のシグニを１枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。あなたの場に他の＜凶蟲＞のシグニがある場合、代わりにターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local kyouchu=aux.ClassFilter(0,RACE_KYOUCHU)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(aux.DiscardCost(1,kyouchu))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local other=Duel.GetMatchingGroup(kyouchu,tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0
    aux.AddPower(e,tc,other and -5000 or -3000)
  end)
  c:RegisterEffect(e1)
end
