-- WX24-D3-19 コードアート　Dレス
-- 【起】《青》《青》《ダウン》：対戦相手のパワー8000以下のシグニ１体を対象とし、それをデッキの一番下に置く。対戦相手の手札が２枚以下の場合、代わりに対戦相手のパワー10000以下のシグニ１体を対象とし、それをデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetEnaCost("{U}{U}")
  e1:SetCost(aux.SelfDownCost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil):GetCount()<=2 and 10000 or 8000
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e1)
end
