-- WXDi-P16-038 アザエラ「微笑みの翼」
-- 【出】手札を４枚まで捨てる：この方法で捨てたカードの枚数に１を加えた枚数のカードを引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 0장 버려도 1장 뽑는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=math.min(4,Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount())
    e:SetLabel(n>0 and Duel.SendToTrash(Duel.SelectDiscard(tp,0,n),REASON_COST+REASON_DISCARD) or 0)
  end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,e:GetLabel()+1) end)
  c:RegisterEffect(e1)
end
