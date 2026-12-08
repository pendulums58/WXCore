-- WX26-P2-027 ??????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsClass(0,RACE_EICHI) end,tp,LOCATION_SZONE,0,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local n=Duel.AnnounceNumber(tp,0,5)
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.AddPower(e,tc,n*1000) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,5)
    if g:GetCount()>0 then aux.ToDeckTopInOrder(tp,g) end
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_LRIG) then return end
    local done=false
    local tr=Effect.CreateEffect(h)
    tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    tr:SetCode(EVENT_ATTACK)
    tr:SetRange(LOCATION_LRIG)
    tr:SetCondition(function(e2,tp2,eg)
      local ac=eg and eg:GetFirst()
      return not done and Duel.GetTurnPlayer()==1-tp2 and ac and ac:IsSigni()
    end)
    tr:SetOperation(function(e2,tp2,eg)
      local ac=eg and eg:GetFirst()
      local lv=ac and ac:GetLevel() or -1
      local top=Duel.GetDecktopGroup(tp2,1):GetFirst()
      if not top then return end
      Duel.SendToTrash(top,REASON_EFFECT)
      if top:IsSigni() and top:GetLevel()==lv then
        if ac and ac:IsLocation(LOCATION_SZONE) then Duel.Banish(ac,REASON_EFFECT) end
        done=true
      end
    end)
    tr:SetReset(RESET_PHASE+PHASE_END,2)
    h:GrantEffect(tr)
  end)
  c:RegisterEffect(e2)
end
