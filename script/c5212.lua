-- WXDi-P05-023 ゆかゆか☆ぶっぶー
-- 【出】：対戦相手のシグニ１体を対象とし、対戦相手が手札を３枚捨てないかぎり、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- 【出】：対戦相手のシグニ１体を対象とし、対戦相手が《無》《無》《無》を支払わないかぎり、ターン終了時まで、それは「【常】：アタックできない。」を得る。
-- 【出】《白》《無》《無》：対戦相手のシグニ１体を対象とし、ターン終了時まで、それは「【常】：アタックできない。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  -- 버리거나 내는 것은 그 능력을 처리할 때. 대상은 발동할 때 고르므로 앞 능력을 본 뒤 같은 시그니를 고를 수 있다(FAQ 1·2)
  for i=0,2 do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i))
    e1:SetCode(EVENT_ON_PLAY)
    if i==2 then e1:SetEnaCost("{W}{C}{C}") end
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e)) then return end
      local p=1-tp
      if i==0 and Duel.GetMatchingGroup(nil,p,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(p) and aux.Discard(p,3)==3 then return end
      if i==1 and Duel.CanPayEna(p,"{C}{C}{C}") and Duel.SelectYesNo(p) and Duel.PayEna(p,"{C}{C}{C}") then return end
      aux.GrantKeyword(e,tc,EFFECT_CANNOT_ATTACK)  -- [まで] ターン終了時まで
    end)
    c:RegisterEffect(e1)
  end
end
