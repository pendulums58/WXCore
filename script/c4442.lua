-- WX26-P2-072 ??????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TO_TRASH)
  e2:SetCondition(function(e,tp,eg,ep,ev,re,r) return (r&REASON_DISCARD)~=0 and Duel.GetTurnPlayer()==tp and Duel.GetPhase()==PHASE_MAIN end)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_ENA,0,nil)
    if eg1:GetCount()>0 and Duel.SelectYesNo(tp) then
      local pick=Duel.SelectCards(tp,eg1,1,1)
      if pick:GetCount()>0 and Duel.SendToTrash(pick,REASON_EFFECT)>0 then
        if h:IsLocation(LOCATION_TRASH) and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 then Duel.PutOnField(h,tp) end
      end
    end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    local sg=g:Filter(function(x) return x:IsSigni() end,nil)
    if sg:GetCount()>0 then
      local pick=Duel.SelectCards(tp,sg,1,1):GetFirst()
      if pick then
        Duel.RevealCards(pick)
        if Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 and Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then
          Duel.PutOnField(pick,tp)
        else
          Duel.SendToHand(pick,tp,REASON_EFFECT)
        end
      end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
  end)
  c:RegisterEffect(lb)
end
