-- WX26-P2-023 ??????????2
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(2)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local hg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_KYOUCHU) end,tp,LOCATION_HAND,0,nil)
    if chk==0 then return hg:GetCount()>0 end
    local dg=Duel.SelectCards(tp,hg,1,1)
    return dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_COST+REASON_DISCARD)>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,-10000) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local opp=1-tp
    local oh=Duel.GetMatchingGroup(nil,opp,LOCATION_HAND,0,nil)
    if oh:GetCount()==0 then return end
    Duel.RevealCards(oh)
    local to_disc=Group.CreateGroup()
    for _,col in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do
      local cg=oh:Filter(function(x) return not to_disc:IsContains(x) and x:IsColor(col) end,nil)
      if cg:GetCount()>0 then
        local pick=Duel.SelectCards(tp,cg,0,1):GetFirst()
        if pick then to_disc:AddCard(pick) end
      end
    end
    if to_disc:GetCount()>0 then Duel.SendToTrash(to_disc,REASON_EFFECT+REASON_DISCARD) end
  end)
  c:RegisterEffect(e2)
end
