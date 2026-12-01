-- WXDi-P02-033 ムジカ／／スプリット
-- 【出】：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
-- 【出】《黒》《無》《無》《無》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 둘 다 같은 시그니를 고를 수 있다(FAQ 1)
  for i,v in ipairs({-10000,-8000}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    if i==2 then e1:SetEnaCost("{B}{C}{C}{C}") end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,v) end  -- [まで] ターン終了時まで
    end)
    c:RegisterEffect(e1)
  end
end
