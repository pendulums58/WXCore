-- WXDi-P14-036 グズ子～クライ～
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから《ガードアイコン》を持たないそれぞれレベルの異なるシグニ２枚を対象とし、それらを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- 조건에 맞는 2장을 대상으로 할 수 없으면 1장도 넣지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,2)
    if top:GetCount()>0 then Duel.SendToTrash(top,REASON_EFFECT) end
    local f=function(x) return x:IsSigni() and not x:HasGuardIcon() end
    local g=Duel.GetMatchingGroup(f,tp,LOCATION_TRASH,0,nil)
    local ok=false
    for x in g:Iter() do for y in g:Iter() do if x~=y and aux.DistinctLevels(Group.CreateGroup(x,y)) then ok=true end end end
    if not ok then return end
    Duel.SetSelectCheck(aux.DistinctLevels)
    local t=Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,2,2,nil):Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if t:GetCount()==2 then Duel.SendToHand(t) end
  end)
  c:RegisterEffect(e1)
end
