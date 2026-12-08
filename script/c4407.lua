-- WX26-P2-036 ???????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    local bg=g:Filter(function(x) return x:IsSigni() and x:IsClass(0,RACE_BUYU) end,nil)
    if bg:GetCount()>0 then
      local c1=Duel.SelectCards(tp,bg,0,1):GetFirst()
      if c1 then Duel.RevealCards(c1); Duel.SendToHand(c1,tp,REASON_EFFECT) end
    end
    local bg2=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) and x:IsSigni() and x:IsClass(0,RACE_BUYU) end,nil)
    local put=nil
    if bg2:GetCount()>0 and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 then
      local c2=Duel.SelectCards(tp,bg2,0,1):GetFirst()
      if c2 then Duel.PutOnField(c2,tp); put=c2 end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
    if put and put:IsLocation(LOCATION_SZONE) then
      local tr=Effect.CreateEffect(put)
      tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      tr:SetCode(EVENT_BANISHED)
      tr:SetRange(LOCATION_SZONE)
      tr:SetCondition(function(e2,tp2,eg,ep,ev,re,r)
        return (r&REASON_BATTLE)~=0 and eg:Filter(function(x) return x:IsSigni() and x:GetReasonCard()==e2:GetHandler() end,nil):GetCount()>0
      end)
      tr:SetOperation(function(e2)
        local h=e2:GetHandler()
        if h:IsLocation(LOCATION_SZONE) then
          Duel.Up(h,REASON_EFFECT)
          aux.GrantKeyword(e2,h,EFFECT_LOSE_ABILITY)
        end
      end)
      tr:SetReset(RESET_PHASE+PHASE_END)
      put:GrantEffect(tr)
    end
  end)
  c:RegisterEffect(e1)
end
