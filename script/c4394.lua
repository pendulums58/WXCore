-- WX26-P2-015 ????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsClass(0,RACE_BUYU) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsLocation(LOCATION_SZONE) then return end
    if Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}") then
      local tr=Effect.CreateEffect(tc)
      tr:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      tr:SetCode(EVENT_BANISHED)
      tr:SetRange(LOCATION_SZONE)
      tr:SetCondition(function(e2,tp2,eg,ep,ev,re,r)
        return (r&REASON_BATTLE)~=0 and eg:Filter(function(x) return x:GetControler()==1-tp2 and x:GetReasonCard()==e2:GetHandler() end,nil):GetCount()>0
      end)
      tr:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return true end
        Duel.SelectTarget(tp2,function(x) return x:IsSigni() end,tp2,0,LOCATION_SZONE,1,1,nil)
      end)
      tr:SetOperation(function(e2,tp2)
        local sc=Duel.GetFirstTarget()
        if not sc or not sc:IsLocation(LOCATION_SZONE) then return end
        if sc:GetLevel()<=2 then Duel.SendToTrash(sc,REASON_EFFECT)
        else Duel.SendToHand(sc,1-tp2,REASON_EFFECT) end
      end)
      tr:SetReset(RESET_PHASE+PHASE_END)
      tc:GrantEffect(tr)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local opp=1-tp
    local top=Duel.GetDecktopGroup(opp,1)
    if top:GetCount()>0 then Duel.RevealCards(top) end
    local oh=Duel.GetMatchingGroup(nil,opp,LOCATION_HAND,0,nil)
    if oh:GetCount()>0 then Duel.RevealCards(oh) end
    local cid=Duel.AnnounceCard(tp)
    -- [??] ??????????????????????????????????????????
    local lo=Effect.CreateEffect(e:GetHandler())
    lo:SetType(EFFECT_TYPE_FIELD)
    lo:SetCode(EFFECT_LOSE_ABILITY)
    lo:SetTargetRange(0,LOCATION_SZONE)
    lo:SetTarget(function(e2,x) return x:IsSigni() and x:IsCardName(cid) end)
    lo:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(lo,tp)
  end)
  c:RegisterEffect(e2)
end
