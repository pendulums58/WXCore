-- WX25-P1-047 リスタート・テンプル
-- 手札をすべて捨て、カードを５枚引く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local h=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
    -- 패가 0장이어도 5장(FAQ 1)
    Duel.Draw(tp,5)
  end)
  c:RegisterEffect(e1)
end
