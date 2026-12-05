-- WXDi-P10-055 紅天　プロメウス
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にある＜天使＞のシグニのパワーの合計が20000以上の場合、対戦相手のパワー10000以下のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 장의 시그니만 센다(아래·붙은 카드는 아니다, FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp)
    if Duel.GetTurnPlayer()~=tp then return false end
    local n=0
    for x in Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_TENSHI),tp,LOCATION_SZONE,0,nil):Iter() do n=n+x:GetPower() end
    return n>=20000
  end)
  e1:SetTarget(aux.BanishPowerTarget(10000))
  e1:SetOperation(function(e,tp)
    if not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}{C}") then return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e1)
end
