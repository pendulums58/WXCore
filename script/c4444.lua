-- WX26-P2-074 ??????????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetOperation(function(e,tp)
    local opp=1-tp
    local top=Duel.GetDecktopGroup(opp,1)
    if top:GetCount()>0 then Duel.RevealCards(top) end
    local oh=Duel.GetMatchingGroup(nil,opp,LOCATION_HAND,0,nil)
    if oh:GetCount()>0 then Duel.RevealCards(oh) end
    local cid=Duel.AnnounceCard(tp)
    -- [??] ????????????????????????????????????????????????????????
    local sh=Effect.CreateEffect(e:GetHandler())
    sh:SetType(EFFECT_TYPE_FIELD)
    sh:SetCode(EFFECT_SHADOW)
    sh:SetTargetRange(LOCATION_SZONE,0)
    sh:SetTarget(function(e2,x) return x:IsSigni() and x:IsClass(0,RACE_BUYU) end)
    sh:SetValue(function(e2,from,rp,burst) return from and from:IsSigni() and from:IsCardName(cid) end)
    sh:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(sh,tp)
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then Duel.SendToHand(tc,1-tp,REASON_EFFECT) end
  end)
  c:RegisterEffect(lb)
end
