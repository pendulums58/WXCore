-- WX24-P4-088 凶魔　バンダースナッチ
-- 【自】《自分ターン》《ターン１回》：あなたの効果によっていずれかのプレイヤーのデッキからカード１枚がトラッシュに置かれたとき、次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。
-- ライフバースト：あなたのトラッシュから＜悪魔＞のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_DECK_TO_TRASH)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp) return Duel.GetTurnPlayer()==tp and rp==tp end)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    -- [まで] 次の対戦相手のターン終了時まで
    if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,4000):SetReset(RESET_PHASE+PHASE_END,2) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_AKUMA),tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local x=Duel.GetFirstTarget()
    if not (x and x:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 then Duel.SendToHand(x) else Duel.PutOnField(x,tp) end
  end)
  c:RegisterEffect(e2)
end
