-- WXDi-P02-055 ブレイブ・シェード
-- あなたのシグニ１体を対象とし、次の対戦相手のターン終了時まで、それのパワーを＋5000し、それは能力を失い、【シャドウ】と「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] 次の対戦相手のターン終了時まで. 능력을 잃은 뒤에 얻는 것은 남는다
    local rs=Duel.GetTurnPlayer()==tp and 2 or 1
    aux.AddPower(e,tc,5000):SetReset(RESET_PHASE+PHASE_END,rs)
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_LOSE_ABILITY)
    e1:SetReset(RESET_PHASE+PHASE_END,rs)
    tc:GrantEffect(e1)
    aux.GrantKeyword(e,tc,EFFECT_SHADOW,RESET_PHASE+PHASE_END):SetReset(RESET_PHASE+PHASE_END,rs)
    aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK,RESET_PHASE+PHASE_END):SetReset(RESET_PHASE+PHASE_END,rs)
  end)
  c:RegisterEffect(e1)
end
