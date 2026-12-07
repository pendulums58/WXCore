-- WX25-P2-112 紅将　パロミデ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のエナゾーンにカードが２枚以上ある場合、あなたのアップ状態のルリグ１体をダウンしてもよい。その後、対戦相手のエナゾーンからこの方法でダウンしたルリグと共通する色を持つカード１枚を対象とし、それをトラッシュに置く。
local s,id=GetID()
local COLORS={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
local function common(x,lc)
  for _,k in ipairs(COLORS) do if x:IsColor(k) and lc:IsColor(k) then return true end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil):GetCount()>=2 end)
  e1:SetOperation(function(e,tp)
    local ups=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
    if ups:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    local l=Duel.SelectCards(tp,ups,1,1):GetFirst()
    Duel.Down(l)
    local tc=Duel.SelectTarget(tp,function(x) return common(x,l) end,tp,0,LOCATION_ENA,1,1,nil):GetFirst()
    if tc then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
