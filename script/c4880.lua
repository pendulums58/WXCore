-- WXDi-P00-054 幻獣　カリュドーン
-- 【自】：このシグニがバニッシュされたとき、カードを１枚引く。
-- 【出】：あなたは手札を１枚捨てる。
-- ライフバースト：対戦相手のパワー１２０００以下のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_BANISHED)
  e1:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  -- 패가 없으면 아무 일도 없고 장에 남는다(FAQ 1)
  e2:SetOperation(function(e,tp) aux.Discard(tp,1) end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(aux.BanishPowerTarget(12000))
  e3:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e3)
end
