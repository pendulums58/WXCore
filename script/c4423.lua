-- WX26-P2-052 ??????
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local sc=Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    if sc then
      local lv=sc:GetLevel()
      Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) and x:GetLevel()==lv end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
    end
  end)
  e1:SetOperation(function(e)
    local tg=Duel.GetTargets()
    if tg then
      for tc in tg:Iter() do
        if tc:IsLocation(LOCATION_SZONE+LOCATION_LRIG+LOCATION_ASSIST) then Duel.Down(tc,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
