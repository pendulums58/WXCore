-- WX26-P2-054 ????????
local s,id=GetID()
function s.initial_effect(c)
  -- [??] ????????????????
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  g0:SetCode(EVENT_ATTACK)
  g0:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(op)
    if op==1 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
    end
  end)
  g0:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local top=Duel.GetDecktopGroup(tp,1):GetFirst()
      if not top then return end
      Duel.RevealCards(top)
      if top:IsLifeBurst() then Duel.Draw(tp,1)
      else Duel.SendToDeckBottom(top) end
    else
      local tc=Duel.GetFirstTarget()
      local wh=Duel.GetMatchingGroup(function(x) return x:IsColor(COLOR_WHITE) end,tp,LOCATION_HAND,0,nil)
      if tc and tc:IsLocation(LOCATION_SZONE) and wh:GetCount()>=3 and Duel.SelectYesNo(tp) then
        local dg=Duel.SelectCards(tp,wh,3,3)
        if dg:GetCount()==3 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT)==3 then
          Duel.SendToHand(tc,tc:GetOwner(),REASON_EFFECT)
        end
      end
    end
  end)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_GRANT)
  e0:SetRange(LOCATION_SZONE)
  e0:SetTargetRange(LOCATION_SZONE,0)
  e0:SetTarget(function(e,x) return x:IsSigni() end)
  e0:SetLabelObject(g0)
  c:RegisterEffect(e0)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local op=Duel.SelectOption(tp,aux.Stringid(id,2),aux.Stringid(id,3))
    e:SetLabel(op)
    if op==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  lb:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToHand(tc,1-tp,REASON_EFFECT) end
    else
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
