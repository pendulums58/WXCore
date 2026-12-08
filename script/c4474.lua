-- WX26-P2-109 ??? ?????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local fg=Duel.GetMatchingGroup(function(x) return x~=e:GetHandler() and x:IsSigni() and x:IsClass(0,RACE_YUGU) end,tp,LOCATION_SZONE,0,nil)
    if fg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local pick=Duel.SelectCards(tp,fg,1,1):GetFirst()
      if pick then
        local lv=pick:GetLevel()
        if Duel.SendToTrash(pick,REASON_EFFECT)>0 then
          local tc=Duel.GetFirstTarget()
          if tc and tc:IsLocation(LOCATION_SZONE) and lv>0 then aux.AddPower(e,tc,-3000*lv) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local ds=Effect.CreateEffect(e:GetHandler())
    ds:SetType(EFFECT_TYPE_FIELD)
    ds:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
    ds:SetProperty(EFFECT_FLAG_NEXT_USE)
    ds:SetTargetRange(1,0)
    ds:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return Duel.GetMatchingGroup(nil,tp2,LOCATION_MDECK,0,nil):GetCount()>=3 end
      local g=Duel.GetDecktopGroup(tp2,3)
      return g:GetCount()==3 and Duel.SendToTrash(g,REASON_EFFECT)==3
    end)
    ds:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(ds,tp)
  end)
  c:RegisterEffect(lb)
end
