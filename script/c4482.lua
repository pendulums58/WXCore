-- WXDi-CP01-002 世怜音女学院 Moon Night
-- 【使用条件】【ドリームチーム】黒のルリグを１体以上含む
-- 【使用条件】このゲームの間にあなたがリレーピースを使用している
-- （両方の【使用条件】を満たさなければならない）
-- あなたのセンタールリグがレベル３以上の場合、対戦相手のデッキの上からカードを２４３４枚トラッシュに置く。
local s,id=GetID()
-- 「このゲームの間にあなたがリレーピースを使用している」
local function cond(e,tp)
  if Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_BLACK) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()==0 then return false end
  return Duel.GetUsedCards(tp,true):Filter(function(x) return x:IsType(TYPE_RELAY) end,nil):GetCount()>=1
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(cond)
  e1:SetOperation(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    if not (lc and lc:GetLevel()>=3) then return end
    -- 모자라면 있는 만큼, 리프레시는 처리 뒤(FAQ 2)
    local g=Duel.GetDecktopGroup(1-tp,2434)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
end
