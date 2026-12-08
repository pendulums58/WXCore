-- WX26-P2-057 紅将姫 アーサー
local s,id=GetID()
local function trash_under(h)
  local ug=h:GetUnderGroup()
  if ug:GetCount()>0 then Duel.SendToTrash(ug,REASON_EFFECT) end
end
aux.LEAVE_GUARD_OPS[id]=function(ge) trash_under(ge:GetHandler()) end
function s.initial_effect(c)
  aux.AddRise(c,function(x) return x:IsSigni() end)
  -- [の間] 相手ターン、自分のシグニが場を離れる場合、このシグニの下のカードをすべてトラッシュに置いて置換
  local function guard_con(e)
    return Duel.GetTurnPlayer()==1-e:GetHandlerPlayer() and e:GetHandler():GetUnderGroup():GetCount()>0
  end
  local e1a=Effect.CreateEffect(c)
  e1a:SetType(EFFECT_TYPE_FIELD)
  e1a:SetDescription(aux.Ability(id,1))
  e1a:SetCode(EFFECT_LEAVE_GUARD)
  e1a:SetRange(LOCATION_SZONE)
  e1a:SetTargetRange(LOCATION_SZONE,0)
  e1a:SetTarget(function(e,x) return x~=e:GetHandler() and x:IsSigni() end)
  e1a:SetLabel(2)
  e1a:SetCondition(guard_con)
  e1a:SetOperation(function(e) trash_under(e:GetHandler()) end)
  c:RegisterEffect(e1a)
  local e1b=Effect.CreateEffect(c)
  e1b:SetType(EFFECT_TYPE_SINGLE)
  e1b:SetDescription(aux.Ability(id,1))
  e1b:SetCode(EFFECT_LEAVE_GUARD)
  e1b:SetRange(LOCATION_SZONE)
  e1b:SetLabel(2)
  e1b:SetCondition(guard_con)
  e1b:SetOperation(function(e) trash_under(e:GetHandler()) end)
  c:RegisterEffect(e1b)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if op==0 then
      local og=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,nil)
      if og:GetCount()>0 then
        local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if sc and sc:IsLocation(LOCATION_SZONE) then Duel.Banish(sc,REASON_EFFECT) end
      end
    else
      Duel.Draw(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
