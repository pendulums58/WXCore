-- WXDi-P15-056 コードハート　Lスピーカ//THE DOOR
-- 【常】：このシグニは同じシグニゾーンに【ゲート】があるかぎり、「【自】：このシグニがアタックしたとき、あなたの場に《防衛者ＭＣ．ＬＩＯＮ－３ｒｄ》がいる場合、《白》《白》を支払ってもよい。そうした場合、このシグニをアップし、ターン終了時まで、このシグニは能力を失う。」を得る。
-- 【自】：あなたのアタックフェイズ開始時、次の対戦相手のターン終了時まで、同じシグニゾーンに【ゲート】があるあなたのすべてのシグニのパワーを＋2000する。
local s,id=GetID()
function s.gated(x) local z=x:GetZone() return z~=nil and Duel.HasGate(z) end
function s.anygate(tp)
  for _,z in ipairs(Duel.GetSigniZones(tp)) do if Duel.HasGate(z) then return true end end
  return false
end
function s.initial_effect(c)
  -- [の間] 【常】 「【自】：このシグニがアタックしたとき、…《白》《白》を支払ってもよい。そうした場合、このシグニをアップし、ターン終了時まで、このシグニは能力を失う。」
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_ATTACK)
  g:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(5875) end,tp,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,0,nil):GetCount()>0 end)
  g:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not Duel.CanPayEna(tp,"{W}{W}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{W}{W}") or not h:IsLocation(LOCATION_SZONE) then return end
    Duel.Up(h)
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(e1)
  end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.gated(e:GetHandler()) end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  -- 그때 【ゲート】가 있는 존의 시그니만(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and s.gated(y) end,tp,LOCATION_SIGNI,0,nil):Iter() do
      -- [まで] 다음 상대 턴 종료 시까지
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_UPDATE_POWER)
      e1:SetValue(2000)
      e1:SetReset(RESET_PHASE+PHASE_END,2)
      x:GrantEffect(e1)
    end
  end)
  c:RegisterEffect(e2)
end
