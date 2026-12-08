-- WX26-P2-065 ???? ??????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsCardName(4403) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) or not Duel.SelectYesNo(tp) then return end
    if Duel.SendToTrash(h,REASON_EFFECT)==0 then return end
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
    local tg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:GetLevel()<=2 end,tp,LOCATION_TRASH,0,nil)
    if tg:GetCount()==0 then return end
    local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) and x:GetLevel()<=2 end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_ENA,0,nil)
    if eg1:GetCount()>=2 and Duel.SelectYesNo(tp) then
      local picks=Duel.SelectCards(tp,eg1,2,2)
      if picks:GetCount()==2 and Duel.SendToTrash(picks,REASON_EFFECT)==2 then
        if sc and sc:IsLocation(LOCATION_TRASH) and (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) then
          Duel.PutOnField(sc,tp,true,false,true)
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_TRASH)
  e2:SetCoinCost(3)
  e2:SetCondition(function(e,tp) return (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) and (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e2)
end
