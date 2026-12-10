-- SPDi01-23 蒼魔　シャークスピア
-- 【起】《ダウン》：あなたのデッキの上からカードを３枚トラッシュに置く。その後、あなたのトラッシュにカードが２０枚以上ある場合、《無》《無》を支払ってもよい。そうした場合、あなたのトラッシュから＜悪魔＞のシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCost(aux.SelfDownCost)
  e1:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT)
    -- 방금 둔 3장도 센다(FAQ 1). 낸 에나도 고를 수 있다(FAQ 3)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()<20 then return end
    if not (Duel.CanPayEna(tp,"{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{C}{C}")) then return end
    local x=Duel.SelectTarget(tp,function(y) return y:IsSigni() and y:IsClass(0,RACE_AKUMA) end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if x then Duel.SendToHand(x) end
  end)
  c:RegisterEffect(e1)
end
