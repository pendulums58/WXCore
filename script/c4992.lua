-- WXDi-P02-020 MC.LION-DOPE
-- 【出】：あなたのデッキの上からカードを５枚見る。その中からカードを１枚まで手札に加え、シグニを２枚まで場に出し、残りを好きな順番でデッキの一番下に置く。それらのシグニの【出】能力は発動しない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 덱이 5장보다 적으면 남은 만큼(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local hc=Duel.SelectCards(tp,g,0,1)
    if hc:GetCount()>0 then Duel.SendToHand(hc) end
    local sg=Duel.SelectCards(tp,g:Filter(function(y) return y:IsSigni() and y:IsLocation(LOCATION_MDECK) end,nil),0,2)
    for x in sg:Iter() do Duel.PutOnField(x,tp,true) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e1)
end
