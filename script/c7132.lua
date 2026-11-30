-- WXK11-061 コードイート　タパサキ
-- 【自】：このシグニがアタックしたとき、対戦相手の手札を見る。対戦相手の手札が０枚の場合、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if h:GetCount()>0 then Duel.ConfirmCards(tp,h) else Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
end
