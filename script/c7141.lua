-- WXK11-070 修築
-- あなたのエナゾーンからすべてのカードをトラッシュに置く。この方法でカードを５枚以上トラッシュに置いた場合、あなたのトラッシュからすべてのカードをデッキに加えてシャッフルする。１０枚以上トラッシュに置いた場合、追加であなたのデッキの一番上のカードをライフクロスに加える。
-- このスペルをゲームから除外する。
-- ライフバースト：あなたのライフクロスが２枚以下の場合、あなたのデッキの一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local n=Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil),REASON_EFFECT)
    -- 10장 이상이면 먼저 덱에 넣고 섞은 뒤 라이프에(FAQ 1)
    if n>=5 then Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil),tp) end
    if n>=10 then Duel.SendToLife(Duel.GetDecktopGroup(tp,1)) end
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_CHECK) then Duel.Exclude(h) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()<=2 then Duel.SendToLife(Duel.GetDecktopGroup(tp,1)) end
  end)
  c:RegisterEffect(e2)
end
