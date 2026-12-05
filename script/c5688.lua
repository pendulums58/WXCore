-- WXDi-P12-081 翠英 マッドグ//ディソナ
-- 【自】：このシグ二がアタックしたとき、【エナチャージ１】をする。このシグニのパワーが15000の場合、代わりに【エナチャージ２】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- 15000 딱일 때만(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    Duel.EnaCharge(tp,(h:IsLocation(LOCATION_SZONE) and h:GetPower()==15000) and 2 or 1)
  end)
  c:RegisterEffect(e1)
end
