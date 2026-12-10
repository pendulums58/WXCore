-- SPDi43-23 大志へ前進 アキノ
-- 【自】：あなたのアタックフェイズ開始時、あなたのアップ状態の白のシグニを２体までダウンしてもよい。その後、レベルがこの方法でダウンしたシグニの数以下の対戦相手のシグニ１体を対象とし、それを手札に戻す。
-- 【起】《ゲーム１回》行こう、てっぺん！《白×0》：【シグニバリア】１つを得る。次の対戦相手のターンの間、あなたのシグニのパワーを＋4000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SIGNI,0,nil)
    local n=0
    for x in Duel.SelectCards(tp,g,0,2):Iter() do
      Duel.Down(x)
      n=n+1
    end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()<=n end,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    Duel.GainBarrier(tp,0,1)
    -- [の間] 「次の対戦相手のターンの間」 그때 장에 있는 시그니 모두(FAQ 1)
    local now=Duel.GetTurnCount()
    local p=Effect.CreateEffect(e:GetHandler())
    p:SetType(EFFECT_TYPE_FIELD)
    p:SetCode(EFFECT_UPDATE_POWER)
    p:SetTargetRange(LOCATION_SZONE,0)
    p:SetTarget(function(e2,x) return x:IsSigni() end)
    p:SetCondition(function() return Duel.GetTurnCount()==now+1 end)
    p:SetValue(4000)
    p:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(p,tp)
  end)
  c:RegisterEffect(e2)
end
