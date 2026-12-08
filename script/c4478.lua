-- WX26-P2-113 ????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local col=e:GetHandler():GetColor()
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    local mg=g:Filter(function(x) return (x:GetColor()&col)~=0 end,nil)
    if mg:GetCount()>0 then
      local pick=Duel.SelectCards(tp,mg,1,1):GetFirst()
      if pick then
        Duel.RevealCards(pick)
        if Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_ENA)==0 then
          Duel.SendToHand(pick,tp,REASON_EFFECT)
        else
          Duel.SendToEna(pick,tp,REASON_EFFECT)
        end
      end
    end
    local rest=g:Filter(function(x) return x:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(rest) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetOperation(function(e,tp)
    local cols={COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}
    local idx=Duel.SelectOption(tp,aux.STR.WHITE,aux.STR.RED,aux.STR.BLUE,aux.STR.GREEN,aux.STR.BLACK)
    local col=cols[idx+1] or COLOR_WHITE
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [??] ???????????????????????
      local ac=Effect.CreateEffect(h)
      ac:SetType(EFFECT_TYPE_SINGLE)
      ac:SetCode(EFFECT_ADD_COLOR)
      ac:SetValue(col)
      ac:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(ac)
    end
  end)
  c:RegisterEffect(e2)
end
