-- WX25-P3-069 コードメイズ　シヤクショ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に他の＜迷宮＞のシグニがある場合、対戦相手のパワー3000以下のシグニ１体を対象とし、《白》を支払ってもよい。そうした場合、それを手札に戻す。それが能力を持たない場合、代わりにそれをトラッシュに置く。
local s,id=GetID()
local function bounce(tc) if tc:HasAbility() then Duel.SendToHand(tc,REASON_EFFECT) else Duel.SendToTrash(tc,REASON_EFFECT) end end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_MEIKYU),tp,LOCATION_SIGNI,0,e:GetHandler()):GetCount()>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=3000 end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) and Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}") then bounce(tc) end
  end)
  c:RegisterEffect(e1)
end
