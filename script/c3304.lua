-- WX24-D3-15 コードアート　Jユブナイル
-- 【出】手札から青のカードを１枚捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。対戦相手の手札が２枚以下の場合、代わりにターン終了時まで、それのパワーを－5000する。
local s,id=GetID()
local function blue(x) return x:IsColor(COLOR_BLUE) end
function s.initial_effect(c)
  -- 상대 패 수는 처리할 때 한 번 본다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(blue,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    Duel.SendToTrash(Duel.SelectDiscard(tp,1,1,blue),REASON_COST+REASON_DISCARD)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    local few=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()<=2
    aux.AddPower(e,tc,few and -5000 or -3000)  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
