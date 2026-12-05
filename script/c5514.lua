-- WXDi-P09-TK03A コードイート　オンタマ (クラフト)
-- （このクラフトは効果以外によっては場に出せない）
-- 『【常】：これにアクセされているシグニが場を離れる場合、代わりにこれをゲームから除外してもよい。そうした場合、そのシグニをダウンする。』
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 근사: 바니시(효과·배틀·룰)만 대신한다. 다운 상태여도 된다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_BANISH_REPLACE)
  e1:SetRange(LOCATION_ACCE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x==e:GetHandler():GetAcceHost() end)
  e1:SetValue(function(e,x) return e:GetHandler():IsLocation(LOCATION_ACCE) end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    Duel.Exclude(e:GetHandler())
    if x and x:IsUp() then Duel.Down(x) end
  end)
  c:RegisterEffect(e1)
end
