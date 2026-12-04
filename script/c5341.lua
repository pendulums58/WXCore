-- WXDi-P07-009 ドーナ　SUN
-- 【自】：あなたのアタックフェイズ開始時、あなたのレベル３の白のシグニ１体を対象とし、次の対戦相手のターン終了時まで、それは「【常】：対戦相手のターンの間、このシグニは【シャドウ（シグニ）】を得る。」を得る。
-- 【起】《ゲーム１回》《白×0》：あなたのトラッシュからそれぞれ共通する色を持つシグニ２枚を対象とし、それらを手札に加える。（無色は色に含まれない）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()==3 and x:IsColor(COLOR_WHITE) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで 얻는 【常】(그 안은 [の間] 상대 턴 동안)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE)
    g:SetDescription(aux.Stringid(id,0))
    g:SetCode(EFFECT_SHADOW)
    g:SetRange(LOCATION_SZONE)
    g:SetCondition(function(e2) return Duel.GetTurnPlayer()~=e2:GetHandlerPlayer() end)
    g:SetValue(function(e2,x) return x and x:IsType(TYPE_SIGNI) end)
    g:SetReset(RESET_PHASE+PHASE_END,2)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local f=function(x) return x:IsSigni() and x:GetColor()&0x1F~=0 end
    local g=Duel.GetMatchingGroup(f,tp,LOCATION_TRASH,0,nil)
    local ok=false
    for a in g:Iter() do for b in g:Iter() do if a~=b and a:GetColor()&b:GetColor()&0x1F~=0 then ok=true end end end
    if not ok then return end
    Duel.SetSelectCheck(function(sg)
      if sg:GetCount()<2 then return true end
      local col=0x1F
      for x in sg:Iter() do col=col&x:GetColor() end
      return col~=0
    end)
    Duel.SelectTarget(tp,f,tp,LOCATION_TRASH,0,2,2,nil)
  end)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) end,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e2)
end
