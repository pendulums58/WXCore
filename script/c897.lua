-- WXDi-P05-084 羅原　ＢＰ
-- 【出】エナゾーンから＜原子＞のシグニ１枚をトラッシュに置き、手札から＜原子＞のシグニを１枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
local s,id=GetID()
s.genshi=aux.ClassFilter(0,RACE_GENSHI)
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local ena=Duel.GetMatchingGroup(s.genshi,tp,LOCATION_ENA,0,nil)
    if chk==0 then return ena:GetCount()>0 and Duel.GetMatchingGroup(s.genshi,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,ena,1,1),REASON_COST)
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,s.genshi),REASON_COST+REASON_DISCARD)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
