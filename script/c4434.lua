-- WX26-P2-063 ??? ????
local s,id=GetID()
local function color_cnt(g)
  local m,multi=0,0
  for x in g:Iter() do
    if x:HasKeyword(EFFECT_MULTI_ENA) then multi=multi+1
    else m=m|x:GetColor() end
  end
  local n=0
  for _,col in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do
    if (m&col)~=0 then n=n+1 end
  end
  return math.min(5,n+multi)
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=10000 end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{C}{C}{C}") and Duel.SelectYesNo(tp) then
      local paid=Duel.SelectEnaCost(tp,"{C}{C}{C}")
      if paid and paid:GetCount()>0 then
        local ccnt=color_cnt(paid)
        if Duel.SendToTrash(paid,REASON_COST)>0 and ccnt>=3 then
          local tc=Duel.GetFirstTarget()
          if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToDeckBottom(tc) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(function(e,tp)
    local m=0
    for x in Duel.GetMatchingGroup(nil,tp,LOCATION_SZONE,0,nil):Iter() do m=m|x:GetColor() end
    local n=0
    for _,col in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do if (m&col)~=0 then n=n+1 end end
    return n>=3
  end)
  e2:SetOperation(function(e,tp) Duel.EnaCharge(tp,1) end)
  c:RegisterEffect(e2)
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
      Duel.EnaCharge(tp,1)
    end
  end)
  c:RegisterEffect(lb)
end
