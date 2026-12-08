-- WX26-P1-063 翠英姫　ダーウィン
-- 【自】：あなたのアタックフェイズ開始時、次の対戦相手のターン終了時まで、このシグニのパワーをあなたの場にある他のシグニのパワーの合計と同じだけ－（マイナス）する。
-- 【起】《緑》：ターン終了時まで、このシグニは【アサシン（このシグニと同じパワーのシグニ）】を得る。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②【エナチャージ１】
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,h)
    local sum=0
    for x in g:Iter() do sum=sum+x:GetPower() end
    if sum>0 then do local p=Effect.CreateEffect(e:GetHandler()) p:SetType(EFFECT_TYPE_SINGLE) p:SetCode(EFFECT_UPDATE_POWER) p:SetValue(-sum) p:SetReset(RESET_PHASE+PHASE_END,2) h:RegisterEffect(p) end end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetEnaCost("{G}")
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【アサシン（このシグニと同じパワーのシグニ）】を得る
      local a=Effect.CreateEffect(h)
      a:SetType(EFFECT_TYPE_SINGLE)
      a:SetCode(EFFECT_ASSASSIN)
      a:SetValue(function(e2,x) return x:GetPower()==e2:GetHandler():GetPower() end)
      a:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(a)
    end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
    else Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(lb)
end
