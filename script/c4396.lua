-- WX26-P2-019 ????? ????
local s,id=GetID()
function s.initial_effect(c)
  -- [??] ??????????????????????????????????????????????????????????????
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_ANY_LEVEL)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_HAND+LOCATION_SZONE+LOCATION_LRIG+LOCATION_ASSIST+LOCATION_ENA+LOCATION_TRASH+LOCATION_MDECK+LOCATION_LIFE+LOCATION_LDECK+LOCATION_LTRASH,0)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()==e:GetHandlerPlayer() end)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_UCHU) end)
  e1:SetValue(1<<1)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local fc=Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil):GetFirst()
    if not fc then return end
    local own=fc:GetControler()
    local loc_s=own==tp and (LOCATION_ENA+LOCATION_TRASH) or 0
    local loc_o=own~=tp and (LOCATION_ENA+LOCATION_TRASH) or 0
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,loc_s,loc_o,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tg=Duel.GetTargets()
    if not tg or tg:GetCount()<2 then return end
    local fc,sc=nil,nil
    for x in tg:Iter() do
      if x:IsLocation(LOCATION_SZONE) then fc=x else sc=x end
    end
    if not fc or not sc then return end
    if not sc:IsLocation(LOCATION_ENA+LOCATION_TRASH) then return end
    local own=fc:GetControler()
    if not Duel.CanPutInstead(sc,fc) then return end
    local z=fc:GetZone()
    local dest=sc:IsLocation(LOCATION_ENA) and LOCATION_ENA or LOCATION_TRASH
    if dest==LOCATION_ENA then Duel.SendToEna(fc,own,REASON_EFFECT)
    else Duel.SendToTrash(fc,REASON_EFFECT) end
    if not fc:IsLocation(LOCATION_SZONE) then
      Duel.PutOnField(sc,own,true,false,true,z)
    end
  end)
  c:RegisterEffect(e2)
end
