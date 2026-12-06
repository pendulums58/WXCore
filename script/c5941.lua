-- WXDi-P15-080 蒼天　ヒラナ//THE DOOR
-- 【常】：このシグニは同じシグニゾーンに【ゲート】があるかぎり、「【自】：あなたのアタックフェイズ開始時、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－3000する。」を得る。
-- （パワーが０以下のシグニはルールによってバニッシュされる）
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
  g:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,-3000) end  -- [まで] ターン終了時まで
  end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.gated(e:GetHandler()) end)
  e1:SetLabelObject(g)
  c:RegisterEffect(e1)
end
