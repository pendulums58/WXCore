-- WXDi-P09-064 羅星　ヴォランス
-- 【出】：対戦相手は手札を２枚まで捨ててもよい。対戦相手はこの方法で捨てたカード１枚につきカードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 장수를 고르는 것은 상대(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local p=1-tp
    local n=math.min(2,Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount())
    if n==0 then return end
    local g=Duel.SelectDiscard(p,0,n)
    if g:GetCount()==0 then return end
    local k=Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
    if k>0 then Duel.Draw(p,k) end
  end)
  c:RegisterEffect(e1)
end
