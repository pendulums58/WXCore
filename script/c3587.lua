-- WX24-P4-005 竜花相搏
-- あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。あなたのライフクロス１枚をクラッシュしてもよい。そうした場合、対戦相手のライフクロス１枚をクラッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 크러시는 맨 위부터(FAQ 1). 라이프 버스트는 턴 플레이어부터(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local g=Duel.GetDecktopGroup(tp,1)
    if g:GetCount()>0 then Duel.SendToLife(g,REASON_EFFECT) end
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    if Duel.Crush(tp,1):GetCount()>0 then Duel.Crush(1-tp,1) end
  end)
  c:RegisterEffect(e1)
end
