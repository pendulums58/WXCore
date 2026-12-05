-- WXDi-P11-032 カーニバル　-罪-
-- 【出】：シグニ１体を対象とし、ターン終了時まで、それは【アサシン】か【ランサー】か「【常】：アタックできない。」を得る。
-- 【出】《無》《無》：シグニ１体を対象とし、ターン終了時まで、それは【アサシン】か【ランサー】か「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  for i,cost in ipairs{false,"{C}{C}"} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if cost then e1:SetEnaCost(cost) end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_SZONE,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e)) then return end
      local k=Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
      aux.GrantKeyword(e,tc,({EFFECT_ASSASSIN,EFFECT_LANCER,EFFECT_CANNOT_ATTACK})[k+1])  -- [まで] ターン終了時まで
    end)
    c:RegisterEffect(e1)
  end
end
