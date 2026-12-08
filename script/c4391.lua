-- WX26-P2-011 ????????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local sel=Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3),aux.Stringid(id,4))
    local mask=0
    for _,m in ipairs(sel) do mask=mask|(1<<m) end
    e:SetLabel(mask)
  end)
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    if (mask&1)~=0 and Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}") then
      Duel.GainBarrier(tp,1,1)
    end
    if (mask&2)~=0 and Duel.CanPayEna(tp,"{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}") then
      local fired=false
      local tr=Effect.CreateEffect(e:GetHandler())
      tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      tr:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
      tr:SetCondition(function() return not fired end)
      tr:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,LOCATION_SZONE,0,1,1,nil)
      end)
      tr:SetOperation(function(e2)
        fired=true
        local sc=Duel.GetFirstTarget()
        if sc and sc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e2,sc,EFFECT_ASSASSIN) end
      end)
      Duel.RegisterEffect(tr,tp)
    end
    if (mask&4)~=0 and Duel.CanPayEna(tp,"{U}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{U}") then
      Duel.Draw(tp,3)
    end
    if (mask&8)~=0 and Duel.CanPayEna(tp,"{G}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}") then
      Duel.EnaCharge(tp,3)
    end
    if (mask&16)~=0 and Duel.CanPayEna(tp,"{B}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{B}") then
      local tg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 end,tp,LOCATION_TRASH,0,nil)
      if tg:GetCount()>0 then
        local c1=Duel.SelectCards(tp,tg,1,1):GetFirst()
        if c1 then
          local g2=tg:Filter(function(x) return x~=c1 and x:GetLevel()~=c1:GetLevel() end,nil)
          local c2=g2:GetCount()>0 and Duel.SelectCards(tp,g2,0,1):GetFirst() or nil
          Duel.PutOnField(c1,tp)
          if c2 and c2:IsLocation(LOCATION_TRASH) and Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):GetCount()<3 then Duel.PutOnField(c2,tp) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
end
