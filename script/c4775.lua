-- WXDi-D06-013 羅原　Ｈｅｇ
-- 【自】：このシグニがバトル以外によってバニッシュされたとき、対戦相手のルリグ１体を対象とし、それをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 파워 0 이하 룰 바니시도(FAQ 1), 에나에 두는 것은 바니시가 아니다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r) return r&REASON_BATTLE==0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG) end,tp,0,LOCATION_LRIG+LOCATION_ASSIST,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end
  end)
  c:RegisterEffect(e1)
end
