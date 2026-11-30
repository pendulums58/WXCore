-- WXDi-P01-057 紅天　ラーマ
-- 【出】：ターン終了時まで、あなたのすべてのシグニのパワーを＋3000する。
-- ライフバースト：対戦相手のパワー12000以下のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  -- 그때 장에 있는 시그니만(FAQ 1)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do
      aux.AddPower(e,x,3000)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(aux.BanishPowerTarget(12000))
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e2)
end
