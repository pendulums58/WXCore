-- WX26-P2-071 ??????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local n=Duel.AnnounceNumber(tp,0,10)
    local top=Duel.GetDecktopGroup(1-tp,1):GetFirst()
    if not top then return end
    Duel.RevealCards(top)
    if top:IsSigni() and top:GetLevel()==n then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  lb:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(lb)
end
