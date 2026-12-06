-- WXDi-P16-074 コードアンチ　マドカ//THE DOOR
-- 【常】：このシグニは同じシグニゾーンに【ゲート】があるかぎり、「【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、ターン終了時まで、それのパワーを－5000する。」を得る。
-- 【自】《ターン１回》：同じシグニゾーンに【ゲート】があるあなたのシグニ１体がバニッシュされたとき、対戦相手は手札を１枚捨てる。
-- ライフバースト：カードを３枚引き、手札を１枚捨てる。
local s,id=GetID()
function s.gated(x) local z=x:GetZone() return z~=nil and Duel.HasGate(z) end
function s.anygate(tp)
  for _,z in ipairs(Duel.GetSigniZones(tp)) do if Duel.HasGate(z) then return true end end
  return false
end
function s.initial_effect(c)
  local g=Effect.CreateEffect(c)
  g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  g:SetDescription(aux.Stringid(id,0))
  g:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  g:SetRange(LOCATION_SZONE)
  g:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  g:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  g:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}") and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-5000) end  -- [まで] ターン終了時まで
  end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.gated(e:GetHandler()) end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  -- 이 시그니 자신이 바니시되어도(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_BANISHED)
  e2:SetRange(LOCATION_SZONE+LOCATION_ENA+LOCATION_TRASH)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg)
    local h=e:GetHandler()
    if not (h:IsLocation(LOCATION_SZONE) or eg:IsContains(h)) then return false end
    return eg:Filter(function(x)
      local z=x:GetPreviousZone()
      return x:GetPreviousControler()==tp and z~=nil and Duel.HasGate(z)
    end,nil):GetCount()>0
  end)
  e2:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e3)
end
