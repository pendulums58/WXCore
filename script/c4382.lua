-- WX26-P2-002 ?????????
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
      local wg=rem:Filter(function(x) return x:IsColor(COLOR_WHITE) end,nil)
      local p2=wg:GetCount()>0 and Duel.SelectCards(tp,wg,0,1) or Group.CreateGroup()
      local to_ena=Group.CreateGroup()
      for x in p1:Iter() do to_ena:AddCard(x) end
      for x in p2:Iter() do to_ena:AddCard(x) end
      if to_ena:GetCount()>0 then Duel.SendToEna(to_ena,tp,REASON_EFFECT) end
      local rest=g:Filter(function(x) return not to_ena:IsContains(x) end,nil)
      if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
    else
      if Duel.GetTurnPlayer()==tp then return end
      if Duel.CanPayEna(tp,"{W}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}{C}") then
        local lv=Duel.AnnounceNumber(tp,0,5)
        -- [??] ???????????????????????????????????????
        local og=Duel.GetMatchingGroup(function(x) return x:GetLevel()==lv end,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,nil)
        for tc in og:Iter() do aux.GrantKeyword(e,tc,EFFECT_LOSE_ABILITY) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
