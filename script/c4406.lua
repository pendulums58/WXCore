-- WX26-P2-035 ???? ??????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local sel=Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    local mask=0
    for _,m in ipairs(sel) do mask=mask|(1<<m) end
    e:SetLabel(mask)
    if (mask&1)~=0 and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) and x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    if (mask&1)~=0 and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) and x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
    end
    if (mask&2)~=0 and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) and x:IsColor(COLOR_BLUE) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then
      Duel.Draw(tp,1)
    end
    if (mask&4)~=0 and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SZONE,0,nil):GetCount()>0 then
      Duel.EnaCharge(tp,1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()==0 then return end
    local sg=g:Filter(function(x) return x:IsSigni() and (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) end,nil)
    local put=Group.CreateGroup()
    for _=1,2 do
      local cand=sg:Filter(function(x) return not put:IsContains(x) and (Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3) end,nil)
      if cand:GetCount()==0 then break end
      local c1=Duel.SelectCards(tp,cand,0,1):GetFirst()
      if not c1 then break end
      Duel.PutOnField(c1,tp)
      put:AddCard(c1)
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
  end)
  c:RegisterEffect(e2)
end
