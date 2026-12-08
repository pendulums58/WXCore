-- WX26-P2-061 ??????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local opp=1-tp
    local oh=Duel.GetMatchingGroup(nil,opp,LOCATION_HAND,0,nil)
    if oh:GetCount()==0 then return end
    local n=math.min(2,oh:GetCount())
    local picks=Duel.SelectCards(tp,oh,n,n)
    if not picks or picks:GetCount()==0 then return end
    local kept={}
    for x in picks:Iter() do
      Duel.PutLrigFaceDown(x)
      if x:IsLocation(LOCATION_LRIG_FACEDOWN) then table.insert(kept,x) end
    end
    if #kept==0 then return end
    local done=false
    local tr=Effect.CreateEffect(e:GetHandler())
    tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    tr:SetCode(EVENT_PHASE_START+PHASE_END)
    tr:SetCondition(function() return not done end)
    tr:SetOperation(function(e2)
      done=true
      for _,x in ipairs(kept) do
        if x:IsLocation(LOCATION_LRIG_FACEDOWN) then Duel.SendToHand(x,opp,REASON_EFFECT) end
      end
    end)
    tr:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(tr,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return true end,tp,0,LOCATION_LRIG_FACEDOWN,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_LRIG_FACEDOWN) then return end
    Duel.RevealCards(tc)
    if tc:IsSigni() then
      Duel.SendToTrash(tc,REASON_EFFECT)
    elseif tc:IsType(TYPE_SPELL) then
      local scid=tc:GetCode()
      -- [??] ?????????????????????????????2???
      local up=Effect.CreateEffect(e:GetHandler())
      up:SetType(EFFECT_TYPE_FIELD)
      up:SetCode(EFFECT_REDUCE_COST)
      up:SetTargetRange(0,1)
      up:SetCondition(function() return Duel.GetTurnPlayer()==1-tp end)
      up:SetTarget(function(e3,x) return x:IsType(TYPE_SPELL) and x:IsCardName(scid) end)
      up:SetEnaCost("{C}")
      up:SetValue(-2)
      up:SetReset(RESET_PHASE+PHASE_END,2)
      Duel.RegisterEffect(up,tp)
    end
  end)
  c:RegisterEffect(e2)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToDeckBottom(tc) end
  end)
  c:RegisterEffect(lb)
end
