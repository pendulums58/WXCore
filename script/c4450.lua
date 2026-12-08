-- WX26-P2-081 ?? ??????
local s,id=GetID()
local function color_cnt(g)
  local m=0
  for x in g:Iter() do m=m|x:GetColor() end
  local n=0
  for _,col in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do if (m&col)~=0 then n=n+1 end end
  return n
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
    local op=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(op)
    if op==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
    else
      local tg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_SZONE,0,nil)
      if color_cnt(tg)>=2 then
        Duel.SelectTarget(tp,function(x) return x~=e:GetHandler() and x:IsSigni() end,tp,LOCATION_SZONE,0,1,1,nil)
      end
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_ENA,0,nil)
      if eg1:GetCount()>0 and Duel.SelectYesNo(tp) then
        local pick=Duel.SelectCards(tp,eg1,1,1)
        if pick:GetCount()>0 and Duel.SendToTrash(pick,REASON_EFFECT)>0 then
          local tc=Duel.GetFirstTarget()
          if tc and tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc,REASON_EFFECT) end
        end
      end
    else
      local tg=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_SZONE,0,nil)
      if color_cnt(tg)<2 then return end
      local eg1=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_ENA,0,nil)
      if eg1:GetCount()>=3 and Duel.SelectYesNo(tp) then
        local picks=Duel.SelectCards(tp,eg1,3,3)
        if picks:GetCount()==3 and Duel.SendToTrash(picks,REASON_EFFECT)==3 then
          local tc=Duel.GetFirstTarget()
          if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_ASSASSIN) end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
end
