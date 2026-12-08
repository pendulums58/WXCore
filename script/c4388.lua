-- WX26-P2-008 ????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1)))
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local g=Duel.GetDecktopGroup(tp,5)
      if g:GetCount()==0 then return end
      local p1=Duel.SelectCards(tp,g,0,2)
      local rem=g:Filter(function(x) return not p1:IsContains(x) end,nil)
      local gg=rem:Filter(function(x) return x:IsColor(COLOR_GREEN) end,nil)
      local p2=gg:GetCount()>0 and Duel.SelectCards(tp,gg,0,1) or Group.CreateGroup()
      local to_ena=Group.CreateGroup()
      for x in p1:Iter() do to_ena:AddCard(x) end
      for x in p2:Iter() do to_ena:AddCard(x) end
      if to_ena:GetCount()>0 then Duel.SendToEna(to_ena,tp,REASON_EFFECT) end
      local rest=g:Filter(function(x) return not to_ena:IsContains(x) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
    else
      if Duel.CanPayEna(tp,"{G}{C}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}{C}{C}") then
        local left=2
        local tr=Effect.CreateEffect(e:GetHandler())
        tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
        tr:SetCode(EVENT_ATTACK)
        tr:SetCondition(function(e2,tp2,eg)
          local ac=eg and eg:GetFirst()
          return left>0 and ac and ac:GetControler()==1-tp2 and (ac:IsSigni() or ac:IsType(TYPE_LRIG))
        end)
        tr:SetOperation(function(e2)
          left=left-1
          Duel.NegateAttack()
        end)
        tr:SetReset(RESET_PHASE+PHASE_END)
        Duel.RegisterEffect(tr,tp)
      end
    end
  end)
  c:RegisterEffect(e1)
end
