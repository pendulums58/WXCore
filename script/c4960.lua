-- WXDi-P01-074 羅星　ピーコック
-- 【自】：このシグニがアタックしたとき、あなたのデッキの一番上を公開する。その後、そのカードがレベル１のシグニの場合、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  -- 공개한 카드는 뒷면으로 돌린다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    if g:Filter(function(x) return x:IsSigni() and aux.RefLevel(tp,x)==1 end,nil):GetCount()==0 then return end
    local sg=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil)
    if sg:GetCount()>0 then Duel.SendToHand(sg) end
  end)
  c:RegisterEffect(e1)
end
