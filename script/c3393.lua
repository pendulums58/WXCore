-- WX24-P1-054 中装　トレット
-- 【自】《ターン１回》：あなたの他の＜アーム＞のシグニがバトルによってシグニ１体をバニッシュしたとき、カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 다른 《中装　トレット》가 바니시해도(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r)
    local b=Duel.GetBanisher()
    return r&REASON_BATTLE~=0 and b and b~=e:GetHandler() and b:GetControler()==tp and b:IsSigni() and b:IsClass(0,RACE_ARM)
  end)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
end
