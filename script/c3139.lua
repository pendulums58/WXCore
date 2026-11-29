-- WX20-051 中盾　スクトゥム
-- 【自】《ターン１回》：アタックフェイズの間、あなたのセンタールリグかシグニ１体がアップ状態になったとき、あなたのシグニ１体を対象とし、それをアップする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_UP)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    local x=eg:GetFirst()
    return ep==tp and Duel.GetPhase()==PHASE_ATTACK and (x:IsSigni() or x:IsLocation(LOCATION_LRIG))
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Up(tc) end
  end)
  c:RegisterEffect(e1)
end
