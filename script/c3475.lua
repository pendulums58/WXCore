-- WX24-P2-063 聖魔　セーレ
-- 【自】：あなたのメインフェイズ開始時、対戦相手のパワー10000以下のシグニ１体を対象とし、このシグニを場からトラッシュに置き《無》を支払ってもよい。そうした場合、それを手札に戻す。
-- 【起】《ダウン》：次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local h,tc=e:GetHandler(),Duel.GetFirstTarget()
    if not h:IsLocation(LOCATION_SIGNI) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) then return end
    Duel.SendToTrash(h,REASON_EFFECT)
    if not Duel.PayEna(tp,"{C}") then return end
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SIGNI) then return end
    -- [まで] 次の対戦相手のターン終了時まで(내 턴 → 엔드 2번)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(4000)
    e1:SetReset(RESET_PHASE+PHASE_END,2)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
end
