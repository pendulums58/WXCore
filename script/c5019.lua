-- WXDi-P02-053 コードメイズ　デカサンバシ
-- 【自】：このシグニの正面のシグニがアタックしたとき、このシグニを他のシグニゾーンに配置してもよい。
-- 【自】：対戦相手のターン終了時、対戦相手のシグニ１体を対象とし、《白》《白》を支払ってもよい。そうした場合、それを手札に戻す。
local s,id=GetID()
function s.initial_effect(c)
  -- 옮기면 정면이 비어 대미지(FAQ 1). 빈 존이 없으면 옮기지 못한다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x:GetControler()~=tp and x:IsSigni() and e:GetHandler():GetFrontCard()==x end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local free={}
    for _,z in ipairs(Duel.GetSigniZones(tp)) do
      if not s.occupied(tp,z) then free[#free+1]=z end
    end
    if #free==0 or not Duel.SelectYesNo(tp) then return end
    Duel.MoveSigni(h,Duel.SelectZone(tp,free))
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{W}{W}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{W}{W}") then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
function s.occupied(tp,z)
  return Duel.GetMatchingGroup(function(x) return x:GetZone()==z end,tp,LOCATION_SZONE+LOCATION_SEED+LOCATION_TRAP,0,nil):GetCount()>0
end
