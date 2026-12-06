-- WX24-P4-072 コードアート　Wオーターカッター
-- 【起】《ターン１回》手札を３枚まで捨てる：あなたの手札からコストの合計が「この方法で捨てたカードの枚数」以下のスペル１枚をコストを支払わずに使用する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if chk==0 then return true end
    local g=Duel.SelectDiscard(tp,0,math.min(3,h:GetCount()))
    local n=g:GetCount()>0 and Duel.SendToTrash(g,REASON_COST+REASON_DISCARD) or 0
    e:SetLabel(n)
  end)
  e1:SetOperation(function(e,tp)
    local n=e:GetLabel()
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_SPELL) and x:GetCostTotal()<=n end,tp,LOCATION_HAND,0,nil)
    local x=Duel.SelectCards(tp,g,1,1):GetFirst()
    if x then Duel.UseFree(x,tp) end
  end)
  c:RegisterEffect(e1)
end
