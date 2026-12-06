-- WXDi-P16-054 幻水姫　アキノ//THE DOOR
-- 【常】：このシグニは同じシグニゾーンに【ゲート】があるかぎり、「【常】：対戦相手のターンの間、このシグニのパワーは＋5000され、このシグニは対戦相手の効果によってバニッシュされない。」を得る。
-- 【自】：このシグニがアタックしたとき、あなたの場に【ゲート】がある場合、以下の２つから１つを選ぶ。
-- ①対戦相手のパワー5000以下のシグニ１体を対象とし、それを手札に戻す。
-- ②カードを２枚引く。
local s,id=GetID()
function s.gated(x) local z=x:GetZone() return z~=nil and Duel.HasGate(z) end
function s.anygate(tp)
  for _,z in ipairs(Duel.GetSigniZones(tp)) do if Duel.HasGate(z) then return true end end
  return false
end
function s.initial_effect(c)
  -- [の間] 【常】 「【常】：対戦相手のターンの間、このシグニのパワーは＋5000され、このシグニは対戦相手の効果によってバニッシュされない。」.
  -- 파워 0 이하 룰 바니시는 막지 않는다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return s.gated(e:GetHandler()) and Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(5000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,0))
  e2:SetCode(EFFECT_NO_MOVE)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) return s.gated(e:GetHandler()) and Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e2:SetValue(function(e,x,to_loc,reason,rp) return reason&REASON_BANISH~=0 and reason&REASON_EFFECT~=0 and rp~=e:GetHandlerPlayer() end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,1))
  e3:SetCode(EVENT_ATTACK)
  e3:SetCondition(function(e,tp) return s.anygate(tp) end)
  e3:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==1 then Duel.Draw(tp,2) return end
    local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e3)
end
