-- WXDi-P13-043 ミュウ　－　ルリタテハ
-- 【出】：対戦相手のシグニを２体まで対象とし、次のあなたのターン終了時まで、それらは能力を失い、それらのパワーを－5000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,0,2,nil)
  end)
  e1:SetOperation(function(e,tp)
    -- [まで] 次のあなたのターン終了時まで
    local n=Duel.GetTurnPlayer()==tp and 3 or 2
    for tc in Duel.GetTargets():Iter() do
      if tc:IsRelateToEffect(e) then
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_LOSE_ABILITY)
        e1:SetReset(RESET_PHASE+PHASE_END,n)
        tc:RegisterEffect(e1)
        aux.AddPower(e,tc,-5000):SetReset(RESET_PHASE+PHASE_END,n)
      end
    end
  end)
  c:RegisterEffect(e1)
end
