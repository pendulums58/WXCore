-- WXDi-P15-059 羅星姫　ノヴァ//THE DOOR
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に【ゲート】がある場合、カードを２枚引き、手札を１枚捨てる。
-- 【自】：このシグニがアタックしたとき、対戦相手は手札を１枚捨てる。このシグニと同じシグニゾーンに【ゲート】がある場合、追加で対戦相手は手札を１枚捨てる。
local s,id=GetID()
function s.gated(x) local z=x:GetZone() return z~=nil and Duel.HasGate(z) end
function s.anygate(tp)
  for _,z in ipairs(Duel.GetSigniZones(tp)) do if Duel.HasGate(z) then return true end end
  return false
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and s.anygate(tp) end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    aux.Discard(tp,1)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetOperation(function(e,tp)
    aux.Discard(1-tp,1)
    if s.gated(e:GetHandler()) then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e2)
end
