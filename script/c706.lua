-- WXDi-P03-077 コードメイズ　アクフク
-- ライフバースト：【エナチャージ１】をする。このターン、あなたは対戦相手のレベル３以下のシグニによってダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] 「このターン」 상대의 레벨 3 이하 시그니가 주는 대미지
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetValue(aux.DAMAGE.SIGNI)
    e1:SetTargetRange(1,0)
    e1:SetTarget(function(e2,x) return x:GetControler()~=tp and x:GetLevel()<=3 end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
