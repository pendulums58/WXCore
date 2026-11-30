-- WX03-005 全身全霊
-- 対戦相手のセンタールリグが青の場合、このカードの基本コストは《緑×1》になる。
-- あなたのデッキの一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 「基本コスト」를 바꾼다. 다른 카드의 감소·増える는 그 뒤에(FAQ)
  aux.SetBaseCostBy(e1,function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
    return lc and lc:IsColor(COLOR_BLUE) and "{G}" or nil
  end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()>0 then Duel.SendToLife(g) end
  end)
  c:RegisterEffect(e1)
end
