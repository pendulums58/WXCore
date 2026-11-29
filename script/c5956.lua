-- WXDi-P16-001A NEXT GATE
-- 【使用条件】【ドリームチーム】白か黒のルリグを１体以上含む
-- このターンにあなたのセンタールリグがグロウしていない場合、チェックゾーンにあるこのカードを裏返し、あなたのセンタールリグはこの《扉の俯瞰者　ウトゥルス》にグロウコストを支払わずにグロウする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 사용 조건: 백이나 흑 루리그가 1체 이상(어시스트로 채워도 된다. FAQ 3)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) or x:IsColor(COLOR_BLACK) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if Duel.CenterGrewThisTurn(tp) or not h:IsLocation(LOCATION_CHECK) then return end
    -- 통상 그로우 조건(레벨·루리그 타입)은 지킨다. 못 하면 뒤집힌 채로 사용이 끝난 피스로 제외(FAQ 2)
    if Duel.Flip(h,5957) then Duel.GrowByEffect(h,tp,false,true) end
  end)
  c:RegisterEffect(e1)
end
