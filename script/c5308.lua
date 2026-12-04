-- WXDi-P06-061 蒼将　ソウイ//メモリア
-- 【出】手札を２枚まで捨てる：この方法で捨てたカード１枚につきカードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 0장도 고를 수 있다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Duel.SelectDiscard(tp,0,2)
    e:SetLabel(g:GetCount()>0 and Duel.SendToTrash(g,REASON_COST+REASON_DISCARD) or 0)
  end)
  e1:SetOperation(function(e,tp) if e:GetLabel()>0 then Duel.Draw(tp,e:GetLabel()) end end)
  c:RegisterEffect(e1)
end
