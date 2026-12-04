-- WXDi-P08-069 翠魔　バン//メモリア
-- 【出】手札を２枚まで捨てる：この方法で捨てたカード１枚につき【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    local d=Duel.SelectDiscard(tp,1,2)
    e:SetLabel(d:GetCount()>0 and Duel.SendToTrash(d,REASON_COST+REASON_DISCARD) or 0)
  end)
  e1:SetOperation(function(e,tp) if e:GetLabel()>0 then Duel.EnaCharge(tp,e:GetLabel()) end end)
  c:RegisterEffect(e1)
end
