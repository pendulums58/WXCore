-- WXDi-P13-041 ミュウ　－　コムラサキ
-- 【出】手札を好きな枚数捨てる：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーをこの方法で捨てたカード１枚につき－10000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 코스트: 패를 원하는 장수(0장도) 버린다. 장수를 라벨에
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local n=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()
    local g=n>0 and Duel.SelectDiscard(tp,0,n) or Group.CreateGroup()
    e:SetLabel(g:GetCount()>0 and Duel.SendToTrash(g,REASON_COST+REASON_DISCARD) or 0)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and e:GetLabel()>0 then aux.AddPower(e,tc,-10000*e:GetLabel()) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
end
