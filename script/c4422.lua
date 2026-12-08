-- WX26-P2-051 ??????????
local s,id=GetID()
local function grant_tax(e,tc)
  if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
  local tr=Effect.CreateEffect(e:GetHandler())
  tr:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  tr:SetCode(EVENT_ATTACK)
  tr:SetOperation(function(e2,tp2)
    local h=e2:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    if Duel.CanPayEna(tp2,"{C}{C}{C}") and Duel.SelectYesNo(tp2) and Duel.PayEna(tp2,"{C}{C}{C}") then return end
    Duel.Banish(h,REASON_EFFECT)
  end)
  tr:SetReset(RESET_PHASE+PHASE_END)
  tc:GrantEffect(tr)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e) grant_tax(e,Duel.GetFirstTarget()) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if chk==0 then return hg:GetCount()>=2 end
    local dg=Duel.SelectCards(tp,hg,2,2)
    return dg:GetCount()==2 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_COST)==2
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e) grant_tax(e,Duel.GetFirstTarget()) end)
  c:RegisterEffect(e2)
end
