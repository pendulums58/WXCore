-- WX26-P2-087 ?? ??????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local hg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local dg=Duel.SelectCards(tp,hg,1,1)
      if dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT)>0 then
        (function() local _h=Duel.GetMatchingGroup(nil,1-tp,LOCATION_HAND,0,nil) if _h:GetCount()>0 then Duel.SendToTrash(Duel.SelectCards(tp,_h,1,1),REASON_DISCARD+REASON_EFFECT) end end)()
      end
    end
  end)
  c:RegisterEffect(e1)
end
