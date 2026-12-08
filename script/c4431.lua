-- WX26-P2-060 ??? ?????
local s,id=GetID()
function s.initial_effect(c)
  -- [??] ??????????? ????????????????????????????????????????????????????
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GAIN_ABILITIES)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_UNDER,0)
  e1:SetCondition(function(e) local tp=e:GetHandlerPlayer();
    return Duel.GetMatchingGroup(function(x) return x:IsCardName(4406) end,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) and x:GetLevel()<=2 end)
  e1:SetValue(ABILITY_CONTINUOUS+ABILITY_AUTO+ABILITY_IGNITION)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_TENSHI) end,tp,LOCATION_TRASH,0,0,3,nil)
  end)
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    local tg=Duel.GetTargets()
    if not h:IsLocation(LOCATION_SZONE) or not tg or tg:GetCount()==0 then return end
    local list={}
    for x in tg:Iter() do
      if x:IsLocation(LOCATION_TRASH) then table.insert(list,x) end
    end
    for i=1,#list do
      for j=i+1,#list do
        if (list[i]:GetColor()&list[j]:GetColor())~=0 then return end
      end
    end
    for _,x in ipairs(list) do Duel.PutUnder(h,x) end
  end)
  c:RegisterEffect(e2)
end
