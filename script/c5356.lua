-- WXDi-P07-035 ナナシ・探索
-- 【出】：あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから《ガードアイコン》を持たないそれぞれレベルの異なるシグニ２枚を対象とし、それらを手札に加える。
-- 【出】《無》：対戦相手のすべてのシグニゾーンに【ウィルス】を１つずつ置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    Duel.SetSelectCheck(aux.DistinctLevels)
    local t=Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil)
    if t:GetCount()>0 then Duel.SendToHand(t) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}")
  e2:SetOperation(function(e,tp) for _,z in ipairs(Duel.GetSigniZones(1-tp)) do Duel.PlaceVirus(z) end end)
  c:RegisterEffect(e2)
end
