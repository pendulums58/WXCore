-- WXDi-P10-029 ウリス・マッド
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから《ガードアイコン》を持たない、共通するクラスを持つシグニ２枚を対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 맞는 2장이 없으면 고르지 않는다
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    Duel.SetSelectCheck(function(sg) return sg:GetCount()<2 or aux.ShareClass(sg) end)
    local t=Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,2,2,nil)
    if t:GetCount()==2 then Duel.SendToHand(t) end
  end)
  c:RegisterEffect(e1)
end
