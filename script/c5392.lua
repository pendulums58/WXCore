-- WXDi-P07-080 コードフード　ツナマヨ
-- 【出】：あなたのシグニの下にあるカード１枚を対象とし、それをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 【トラップ】·【シード】·뒷면은 「下にあるカード」가 아니다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local g=Group.CreateGroup()
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do g:Merge(x:GetUnderGroup()) end
    if g:GetCount()>0 then Duel.SelectTargetGroup(tp,g,1,1) end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e1)
end
