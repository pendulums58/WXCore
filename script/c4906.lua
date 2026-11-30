-- WXDi-P01-005 NIGHTMARE■STEP (ピース)
-- 【使用条件】あなたの場に緑と黒のルリグがいる
-- あなたのトラッシュにカードが２５枚以上ある場合、対戦相手のすべてのシグニをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.has(tp,COLOR_GREEN) and s.has(tp,COLOR_BLACK) end)
  -- 코스트로 낸 카드도 센다. 바니시가 아니다. 장의 시그니만(FAQ 2~4)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()<25 then return end
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil)
    if g:GetCount()>0 then Duel.SendToEna(g) end
  end)
  c:RegisterEffect(e1)
end
function s.has(tp,col)
  return Duel.GetMatchingGroup(function(x) return x:IsColor(col) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
end
