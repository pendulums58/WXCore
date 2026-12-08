-- WX26-P2-009 ???????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsLocation(LOCATION_LRIG) end,tp,LOCATION_LRIG,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    if not (Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=4) then return end
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_LRIG) then return end
    local g1=Effect.CreateEffect(e:GetHandler())
    g1:SetType(EFFECT_TYPE_IGNITION)
    g1:SetDescription(aux.Ability(id,0))
    g1:SetRange(LOCATION_LRIG)
    g1:SetExceedCost(1)
    g1:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,0,LOCATION_SZONE,1,1,nil)
    end)
    g1:SetOperation(function(e2)
      local sc=Duel.GetFirstTarget()
      if sc and sc:IsLocation(LOCATION_SZONE) then
        aux.GrantKeyword(e2,sc,EFFECT_LOSE_ABILITY)
        aux.AddPower(e2,sc,-15000)
      end
    end)
    g1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g1)
    local g2=Effect.CreateEffect(e:GetHandler())
    g2:SetType(EFFECT_TYPE_IGNITION)
    g2:SetDescription(aux.Ability(id,1))
    g2:SetRange(LOCATION_LRIG)
    g2:SetExceedCost(1)
    g2:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      local cl=Duel.GetMatchingGroup(nil,tp2,LOCATION_LRIG,0,nil):GetFirst()
      local col=cl and cl:GetColor() or 0
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() and (x:GetColor()&col)~=0 end,tp2,LOCATION_TRASH,0,0,2,nil)
    end)
    g2:SetOperation(function(e2,tp2)
      local g=Duel.GetTargets()
      if g and g:GetCount()>0 then Duel.SendToHand(g,tp2,REASON_EFFECT) end
    end)
    g2:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g2)
    local g3=Effect.CreateEffect(e:GetHandler())
    g3:SetType(EFFECT_TYPE_IGNITION)
    g3:SetDescription(aux.Ability(id,2))
    g3:SetRange(LOCATION_LRIG)
    g3:SetCountLimit(1)
    g3:SetExceedCost(2)
    g3:SetOperation(function(e2,tp2)
      local opp=1-tp2
      local lc=Duel.GetMatchingGroup(nil,opp,LOCATION_LIFE,0,nil)
      local paid=false
      if lc:GetCount()>0 and Duel.SelectYesNo(opp) then
        local pick=Duel.SelectCards(opp,lc,1,1):GetFirst()
        if pick and Duel.SendToTrash(pick,REASON_EFFECT)>0 then paid=true end
      end
      if not paid then
        local ld=Duel.GetMatchingGroup(function(x) return not x:IsType(TYPE_CRAFT) end,opp,LOCATION_LDECK,0,nil)
        if ld:GetCount()>0 then
          local pick=Duel.SelectCards(opp,ld,1,1):GetFirst()
          if pick then Duel.SendToLrigTrash(pick,REASON_EFFECT) end
        end
      end
    end)
    g3:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g3)
  end)
  c:RegisterEffect(e1)
end
