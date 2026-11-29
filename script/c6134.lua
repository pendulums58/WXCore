-- WXEX2-21 邪眼の閻魔　ウリス
-- 【自】：このルリグがアタックしたとき、あなたのトラッシュにある＜悪魔＞のシグニ１枚につき対戦相手のデッキの上からカードを１枚トラッシュに置く。この方法で対戦相手のデッキが０枚になった場合、そのアタックの間、対戦相手は【ガード】ができない。
-- 【起】《黒》：あなたのデッキの上からカードを６枚トラッシュに置く。
-- 【起】《アタックフェイズアイコン》エクシード５：すべてのシグニをトラッシュに置き、すべてのキーをルリグトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 덱이 0장이 되면 리프레시한 뒤 대미지(FAQ 1). 두 번째 어택은 그때 0장인지 다시 본다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local n=Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_AKUMA),tp,LOCATION_TRASH,0,nil):GetCount()
    if n>0 then Duel.SendToTrash(Duel.GetDecktopGroup(1-tp,n),REASON_EFFECT) end
    if Duel.GetMatchingGroup(nil,tp,0,LOCATION_MDECK,nil):GetCount()>0 then return end
    -- [まで] 「そのアタックの間」: 이 턴 끝까지로 근사
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_GUARD)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetEnaCost("{B}")
  e2:SetOperation(function(e,tp) Duel.SendToTrash(Duel.GetDecktopGroup(tp,6),REASON_EFFECT) end)
  c:RegisterEffect(e2)
  -- 두 플레이어 모두(FAQ 2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetTiming(TIMING_ATTACK)
  e3:SetExceedCost(5)
  e3:SetOperation(function(e,tp)
    Duel.SendToTrash(Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,nil),REASON_EFFECT)
    local keys=Duel.GetMatchingGroup(nil,tp,LOCATION_KEY,LOCATION_KEY,nil)
    if keys:GetCount()>0 then Duel.SendToLrigTrash(keys,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
