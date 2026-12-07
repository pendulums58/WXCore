-- WX25-P3-073 フラッシュ・スフィア
-- あなたの＜迷宮＞のシグニ１体を対象とし、ターン終了時まで、それは「【自】：このシグニがアタックしたとき、対戦相手のパワー5000以下のシグニ１体を対象とし、それを手札に戻す。それが能力を持たない場合、代わりにそれをトラッシュに置く。」を得る。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それを手札に戻す。
local s,id=GetID()
local function bounce(tc) if tc:HasAbility() then Duel.SendToHand(tc,REASON_EFFECT) else Duel.SendToTrash(tc,REASON_EFFECT) end end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,aux.ClassFilter(0,RACE_MEIKYU),tp,LOCATION_SIGNI,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_ATTACK)
    g:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp2,0,LOCATION_SIGNI,1,1,nil)
    end)
    g:SetOperation(function(e2) local t=Duel.GetFirstTarget() if t and t:IsRelateToEffect(e2) then bounce(t) end end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e9:SetOperation(function(e) local tc=Duel.GetFirstTarget() if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end end)
  c:RegisterEffect(e9)
end
