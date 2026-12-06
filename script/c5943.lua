-- WXDi-P15-082 蒼魔　バン//THE DOOR
-- 【常】：このシグニは同じシグニゾーンに【ゲート】があるかぎり、「【自】：あなたのアタックフェイズ開始時、対戦相手は手札を１枚捨てる。」を得る。
-- 【自】：あなたのターン終了時、【ゲート】があるあなたのシグニゾーンの正面にある対戦相手のシグニ１体を対象とし、それをデッキの一番下に置く。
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
  g:SetOperation(function(e,tp) aux.Discard(1-tp,1) end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.gated(e:GetHandler()) end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
  -- 【ゲート】 존에 시그니가 없어도 그 정면을. 【ゲート】가 여럿이어도 1번(FAQ 2·3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local fronts={}
    for _,z in ipairs(Duel.GetSigniZones(tp)) do
      if Duel.HasGate(z) then
        local f=Duel.GetFrontZone(z)
        if f then fronts[f]=true end
      end
    end
    Duel.SelectTarget(tp,function(x) local z=x:GetZone() return x:IsSigni() and z~=nil and fronts[z]==true end,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToDeckBottom(tc,false) end
  end)
  c:RegisterEffect(e2)
end
