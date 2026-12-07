-- WX25-P1-049 リル・炎盾
-- 【出】：対戦相手のパワー20000以下のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- 【出】《無》《無》：対戦相手のパワー20000以下のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  for i=0,1 do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i))
    e1:SetCode(EVENT_ON_PLAY)
    if i==1 then e1:SetEnaCost("{C}{C}") end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=20000 end,tp,0,LOCATION_SIGNI,1,1,nil)
    end)
    e1:SetOperation(function(e)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK) end
    end)
    c:RegisterEffect(e1)
  end
end
