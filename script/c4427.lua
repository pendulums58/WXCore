-- WX26-P2-056 ??? ?????
local s,id=GetID()
local function color_cnt(g)
  local m=0
  for x in g:Iter() do m=m|x:GetColor() end
  local n=0
  for _,col in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do
    if (m&col)~=0 then n=n+1 end
  end
  return n
end
function s.initial_effect(c)
  -- [??] ?????????????2000??
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and color_cnt(Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil))>=3
  end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=10000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local hg=Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil)
    if hg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local dg=Duel.SelectCards(tp,hg,1,1)
      if dg:GetCount()>0 and Duel.SendToTrash(dg,REASON_DISCARD+REASON_EFFECT)>0 then
        local tc=Duel.GetFirstTarget()
        if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc) end
      end
    end
  end)
  c:RegisterEffect(e2)
end
