-- WXDi-P15-057 幻獣神　LOVIT//THE DOOR
-- 【常】：このシグニと同じシグニゾーンに【ゲート】があるかぎり、このシグニのパワーは＋3000され、このシグニは「【常】：対戦相手のターンの間、【シャドウ】を得る。」を得る。
-- 【自】：あなたのターン終了時、あなたの場に【ゲート】がある場合、あなたのトラッシュから《ガードアイコン》を持つシグニ１枚を対象とし、《無》を支払ってもよい。そうした場合、それを手札に加える。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをトラッシュに置く。
local s,id=GetID()
function s.gated(x) local z=x:GetZone() return z~=nil and Duel.HasGate(z) end
function s.anygate(tp)
  for _,z in ipairs(Duel.GetSigniZones(tp)) do if Duel.HasGate(z) then return true end end
  return false
end
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.gated(e:GetHandler()) end)
  e1:SetValue(3000)
  c:RegisterEffect(e1)
  -- 「【常】：対戦相手のターンの間、【シャドウ】を得る。」를 얻는 것: 같은 조건으로 직접 건다
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return s.gated(e:GetHandler()) and Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EVENT_TURN_END)
  e3:SetRange(LOCATION_SZONE)
  e3:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and s.anygate(tp) end)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.CanPayEna(tp,"{C}")) or not Duel.SelectYesNo(tp) then return end
    if (Duel.PayEna(tp,"{C}")) and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_LIFEBURST)
  e4:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e4:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e4)
end
