-- WXDi-P12-064 紅天　アノウズ//ディソナ
-- 【自】《ターン１回》：あなたの《ディソナアイコン》のシグニ１体がアタックしたとき、ターン終了時まで、そのシグニのパワーを＋5000する。
-- ライフバースト：対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    local x=eg:GetFirst()
    return x and x:GetControler()==tp and x:IsSigni() and x:IsSetCard(SET_DISSONA)
  end)
  e1:SetOperation(function(e,tp,eg)
    local x=eg:GetFirst()
    if x and x:IsLocation(LOCATION_SZONE) then aux.AddPower(e,x,5000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(8000))
  e2:SetOperation(aux.BanishOp)
  c:RegisterEffect(e2)
end
