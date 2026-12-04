-- WXDi-P06-055 紅天　アフロディテ
-- 【自】：あなたのアタックフェイズ開始時、対戦相手のパワー12000以下のシグニ１体を対象とし、あなたの手札から＜天使＞のシグニを６枚公開し《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    local f=aux.ClassFilter(0,RACE_TENSHI)
    if not (tc and tc:IsRelateToEffect(e)) or Duel.GetMatchingGroup(f,tp,LOCATION_HAND,0,nil):GetCount()<6 or not Duel.CanPayEna(tp,"{R}{C}") then return end
    if aux.RevealFromHand(tp,f,6):GetCount()<6 or not Duel.PayEna(tp,"{R}{C}") then return end
    if tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
