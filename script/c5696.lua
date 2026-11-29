-- WXDi-P13-003A 未知の邂逅
-- 【使用条件】【ドリームチーム】白か黒のルリグを１体以上含む
-- このターンにあなたがセンタールリグをグロウしていない場合、手札をすべて捨てあなたのエナゾーンからすべてのカードをトラッシュに置く。この方法でカードが５枚以上トラッシュに置かれた場合、チェックゾーンにあるこのカードを裏返し、あなたのセンタールリグはこの《未知の巫女　マユ》にグロウコストを支払わずにグロウする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) or x:IsColor(COLOR_BLACK) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.CenterGrewThisTurn(tp) then return end
    local n=Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil),REASON_EFFECT+REASON_DISCARD)
    n=n+Duel.SendToTrash(Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil),REASON_EFFECT)
    if n<5 or not h:IsLocation(LOCATION_CHECK) then return end
    -- 통상 그로우 조건은 지킨다. 못 하면 뒤집힌 채로 사용이 끝난 피스로 제외(FAQ 2)
    if Duel.Flip(h,5697) then Duel.GrowByEffect(h,tp,false,true) end
  end)
  c:RegisterEffect(e1)
end
