-- WXDi-P02-041 羅輝石　ロイヤルブルー
-- 【起】《ターン１回》《青×0》：対戦相手の凍結状態のシグニ１体を対象とし、ターン終了時まで、それは「【自】：アタックフェイズ開始時、あなたが《無》《無》を支払わないかぎり、このシグニをバニッシュする。」を得る。
-- ライフバースト：対戦相手のルリグ１体と対戦相手のシグニ１体を対象とし、それらを凍結する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsFrozen() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  -- 2번 주면 따로따로 낸다(FAQ 1)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで 얻는 【自】
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    g:SetRange(LOCATION_SZONE)
    g:SetOperation(function(e2,tp2)
      local h=e2:GetHandler()
      if Duel.CanPayEna(tp2,"{C}{C}") and Duel.SelectYesNo(tp2,h,aux.Stringid(id,0)) and Duel.PayEna(tp2,"{C}{C}") then return end
      if h:IsLocation(LOCATION_SZONE) then Duel.Banish(h) end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then Duel.Freeze(x) end
    end
  end)
  c:RegisterEffect(e2)
end
