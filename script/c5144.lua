-- WXDi-P04-029 タウィル＝ハングアウト
-- 【出】：対戦相手のシグニ１体を対象とし、それをバニッシュする。
-- 【出】手札を３枚まで捨てる：この方法で捨てたカードの枚数に等しい枚数のカードを引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()>0 end
    e:SetLabel(Duel.SendToTrash(Duel.SelectDiscard(tp,1,3),REASON_COST+REASON_DISCARD))
  end)
  e2:SetOperation(function(e,tp) if e:GetLabel()>0 then Duel.Draw(tp,e:GetLabel()) end end)
  c:RegisterEffect(e2)
end
