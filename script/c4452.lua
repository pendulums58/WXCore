-- WX26-P2-083 ????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:CanBeLevel(1) end,tp,LOCATION_ENA,0,nil)
    if eg1:GetCount()>=3 and Duel.SelectYesNo(tp) then
      local picks=Duel.SelectCards(tp,eg1,3,3)
      if picks:GetCount()==3 and Duel.SendToTrash(picks,REASON_EFFECT)==3 then
        local h=e:GetHandler()
        if h:IsLocation(LOCATION_SZONE) then
          local op=Duel.SelectOption(tp,h,aux.STR.ASSASSIN,aux.STR.DOUBLE_CRUSH)
          aux.GrantKeyword(e,h,op==0 and EFFECT_ASSASSIN or EFFECT_DOUBLE_CRUSH)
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
  e2:SetCoinCost(2)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
