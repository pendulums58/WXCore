-- WXDi-P10-049 幻怪　コックリサン
-- 【起】このシグニを場からトラッシュに置く：あなたの白のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは「【自】：このシグニがバニッシュされたとき、このシグニをエナゾーンからダウン状態で場に出す。」を得る。
-- ライフバースト：カードを１枚引く。このターン、あなたの手札にあるシグニは《ガードアイコン》を得る。（《ガードアイコン》を持つシグニは【ガード】を得る）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SendToTrash(e:GetHandler(),REASON_COST)
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  -- 빈 시그니 존 어디든. 다시 나온 시그니는 새 객체라 이 능력이 없다(FAQ 1·2)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_BANISHED)
    g:SetOperation(function(e2,tp2)
      local x=e2:GetHandler()
      if x:IsLocation(LOCATION_ENA) then Duel.PutOnField(x,tp2,false,true) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    -- [の間] 「このターン」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_GUARD_ICON)
    e1:SetTargetRange(LOCATION_HAND,0)
    e1:SetTarget(function(e2,x) return x:IsSigni() end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
