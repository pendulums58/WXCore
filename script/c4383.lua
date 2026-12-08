-- WX26-P2-003 ????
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
      Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,LOCATION_SZONE,0,1,1,nil)
    end)
    g1:SetOperation(function(e2)
      local sc=Duel.GetFirstTarget()
      if sc and sc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e2,sc,EFFECT_ASSASSIN) end
    end)
    g1:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g1)
    local g2=Effect.CreateEffect(e:GetHandler())
    g2:SetType(EFFECT_TYPE_IGNITION)
    g2:SetDescription(aux.Ability(id,1))
    g2:SetRange(LOCATION_LRIG)
    g2:SetExceedCost(1)
    g2:SetOperation(function(e2,tp2)
      local opp=1-tp2
      local lb=Duel.GetBarrier(opp,1)
      local sb=Duel.GetBarrier(opp,0)
      if lb>0 and sb>0 then
        local op=Duel.SelectOption(tp2,aux.STR.LRIG_BARRIER,aux.STR.SIGNI_BARRIER)
        Duel.GainBarrier(opp,op==0 and 1 or 0,-1)
      elseif lb>0 then
        Duel.GainBarrier(opp,1,-1)
      elseif sb>0 then
        Duel.GainBarrier(opp,0,-1)
      end
    end)
    g2:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g2)
    local g3=Effect.CreateEffect(e:GetHandler())
    g3:SetType(EFFECT_TYPE_IGNITION)
    g3:SetDescription(aux.Ability(id,2))
    g3:SetRange(LOCATION_LRIG)
    g3:SetExceedCost(2)
    g3:SetOperation(function(e2,tp2)
      Duel.Draw(tp2,5)
      local hg=Duel.GetMatchingGroup(nil,tp2,LOCATION_HAND,0,nil)
      local d=0
      if hg:GetCount()>0 then
        local dg=Duel.SelectCards(tp2,hg,0,math.min(5,hg:GetCount()))
        if dg:GetCount()>0 then d=Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT) end
      end
      local ol=Duel.GetMatchingGroup(nil,tp2,0,LOCATION_LRIG,nil):GetFirst()
      if d>0 and ol and ol:GetLevel()>=3 then
        local oe=Duel.GetMatchingGroup(nil,tp2,0,LOCATION_ENA,nil)
        if oe:GetCount()>0 then
          local n=math.min(d,oe:GetCount())
          local tg=Duel.SelectCards(1-tp2,oe,n,n)
          if tg:GetCount()>0 then Duel.SendToTrash(tg,REASON_EFFECT) end
        end
      end
    end)
    g3:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g3)
  end)
  c:RegisterEffect(e1)
end
