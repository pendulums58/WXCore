-- WX26-P2-062 ??? ????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and e:GetHandler():GetPower()<=20000
      and Duel.GetMatchingGroup(function(x) return x:IsCardName(4401) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local goal=e:GetHandler():GetPower()
    local og=Duel.GetMatchingGroup(nil,tp,0,LOCATION_SZONE,nil)
    if og:GetCount()==0 then return end
    Duel.SetSelectCheck(function(g)
      local sum=0
      for x in g:Iter() do sum=sum+x:GetPower() end
      return sum==goal
    end)
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,0,og:GetCount(),nil)
  end)
  e1:SetOperation(function(e,tp)
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_ENA,0,nil)
    if eg1:GetCount()>=2 and Duel.SelectYesNo(tp) then
      local picks=Duel.SelectCards(tp,eg1,2,2)
      if picks:GetCount()==2 and Duel.SendToTrash(picks,REASON_EFFECT)==2 then
        local tg=Duel.GetTargets()
        if tg and tg:GetCount()>0 then
          local fg=tg:Filter(function(x) return x:IsLocation(LOCATION_SZONE) end,nil)
          if fg:GetCount()>0 then Duel.Banish(fg,REASON_EFFECT) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    local n=Duel.AnnounceNumber(tp,0,5)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e,h,n*1000) end
  end)
  c:RegisterEffect(e2)
end
