-- WXK11-068 コードアート　Ｃ・Ｍ・Ｒ
-- 【常】：対戦相手のターンの間、対戦相手は自分の効果によってカードをデッキからエナゾーンに移動できない。
-- 【起】《ターン１回》エナゾーンからすべてのカードをトラッシュに置く：対戦相手のレベル３以下のシグニ１体を対象とし、この方法でカードが１枚以上トラッシュに置かれた場合、それをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 【エナチャージ】도 막는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_NO_MOVE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(0,LOCATION_MDECK)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(function(e,x,to_loc,reason,rp) return reason&REASON_EFFECT~=0 and rp~=e:GetHandlerPlayer() and to_loc&LOCATION_ENA~=0 end)
  c:RegisterEffect(e1)
  -- 「バニッシュされない」로 막지 못한다(FAQ 3). 0장이어도 코스트는 낸 것
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil),REASON_COST))
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=3 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and e:GetLabel()>0 then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e2)
end
