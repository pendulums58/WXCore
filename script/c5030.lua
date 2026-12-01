-- WXDi-P02-067 蒼天　ガギエル
-- 【自】：このシグニがアタックしたとき、カードを１枚引き、手札を１枚捨てる。
-- 【出】：カードを１枚引き、手札を１枚捨てる。
-- ライフバースト：対戦相手のシグニ１体を対象とし、それをダウンし凍結する。カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  for i,code in ipairs({EVENT_ATTACK,EVENT_ON_PLAY}) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(code)
    e1:SetOperation(function(e,tp)
      Duel.Draw(tp,1)
      aux.Discard(tp,1)
    end)
    c:RegisterEffect(e1)
  end
  -- 대상이 없어도 뽑는다(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then
      Duel.Down(tc)
      Duel.Freeze(tc)
    end
    Duel.Draw(tp,1)
  end)
  c:RegisterEffect(e2)
end
