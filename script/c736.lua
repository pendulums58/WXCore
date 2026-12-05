-- WXDi-P09-081 羅原　まほまほ//メモリア
-- 【自】：このシグニがアタックしたとき、対戦相手が手札を１枚捨てないかぎり、対戦相手のデッキの上からカードを４枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local p=1-tp
    if Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>0 and Duel.SelectYesNo(p) and aux.Discard(p,1)>0 then return end
    local g=Duel.GetDecktopGroup(p,4)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
