-- WX24-P4-084 コードメイズ　ヨルトンネル
-- 【出】：対戦相手の場にあるすべてのシグニを好きなように配置し直す。
-- 【起】《ターン１回》デッキの上からカードを３枚トラッシュに置く：次の対戦相手のターン終了時まで、このシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) Duel.Rearrange(tp,1-tp) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return Duel.GetMatchingGroup(nil,tp,LOCATION_MDECK,0,nil):GetCount()>=3 end
    Duel.SendToTrash(Duel.GetDecktopGroup(tp,3),REASON_COST)
  end)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    -- [まで] 次の対戦相手のターン終了時まで
    if h:IsLocation(LOCATION_SIGNI) then aux.AddPower(e,h,4000):SetReset(RESET_PHASE+PHASE_END,2) end
  end)
  c:RegisterEffect(e2)
end
