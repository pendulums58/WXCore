-- PR-Di017A 白熱する黒白
-- カードを2枚引く。その後、あなたのライフクロスが1枚以下の場合、チェックゾーンにあるこのカードを裏返して≪REV:アンコーリング≫を場に出す。（場に出せなかった場合はトラッシュに置く）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local h=e:GetHandler()
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()>1 or not h:IsLocation(LOCATION_CHECK) then return end
    -- 못 내면 체크 존에 남고, 사용이 끝나 앞면(스펠)으로 트래시에 간다
    if Duel.Flip(h,318) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e1)
end
