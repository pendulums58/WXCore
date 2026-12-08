-- WX26-P2-031 ????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetEnaCost("{C}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_TRASH) then return end
    if Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 and Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then
      Duel.PutOnField(tc,tp)
    else
      Duel.SendToHand(tc,tp,REASON_EFFECT)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local done=false
    local tr=Effect.CreateEffect(h)
    tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    tr:SetCode(EVENT_DAMAGE)
    tr:SetCondition(function(e2,tp2,eg,ep,ev,re,r,rp)
      return not done and ep==1-tp2 and rp==tp2
    end)
    tr:SetOperation(function(e2,tp2)
      done=true
      local op=Duel.SelectOption(tp2,aux.Stringid(id,0),aux.Stringid(id,1))
      if op==0 then
        local ld=Duel.GetMatchingGroup(function(x) return not x:IsType(TYPE_CRAFT) end,1-tp2,LOCATION_LDECK,0,nil)
        if ld:GetCount()>0 then
          local pick=Duel.SelectCards(1-tp2,ld,1,1):GetFirst()
          if pick then Duel.SendToLrigTrash(pick,REASON_EFFECT) end
        end
      else
        Duel.Damage(1-tp2,1)
      end
    end)
    tr:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(tr,tp)
  end)
  c:RegisterEffect(e2)
end
