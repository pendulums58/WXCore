-- WX24-P1-079 凶魔　フォラス
-- 【自】：このシグニがコストか効果によって場からトラッシュに置かれたとき、あなたのトラッシュから＜悪魔＞のシグニ１枚を対象とし、《黒》を支払ってもよい。そうした場合、それを手札に加える。
-- 【起】《ダウン》：あなたのデッキの上からカードを３枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 트래시에 간 이 시그니 자신도 대상이 된다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_TO_TRASH)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    return e:GetHandler():IsPreviousLocation(LOCATION_SIGNI) and r&(REASON_EFFECT|REASON_COST)~=0 and r&REASON_BANISH==0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_AKUMA),tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp) Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_EFFECT) end)
  c:RegisterEffect(e2)
end
