-- WX26-P2-059 ??? ????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsCardName(4397) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    local hg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 then
      local dg=Duel.SelectCards(tp,hg,0,1)
      if dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT)>0 then
        local oh=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil)
        if oh:GetCount()>0 then
          local od=Duel.SelectCards(1-tp,oh,1,1)
          if od:GetCount()>0 then Duel.SendToTrash(od,REASON_DISCARD+REASON_EFFECT) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_ENA,0,nil)
    if chk==0 then return eg1:GetCount()>0 end
    local pick=Duel.SelectCards(tp,eg1,1,1)
    return pick:GetCount()>0 and Duel.SendToTrash(pick,REASON_COST)>0
  end)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,2)
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 then
      local dg=Duel.SelectCards(tp,hg,1,1)
      if dg:GetCount()>0 then Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e2)
end
