-- WXDi-P05-073 ツヴァイ＝イラクサ
-- ライフバースト：対戦相手のパワー5000以上のシグニ１体を対象とし、《無》を支払ってもよい。そうした場合、それをエナゾーンに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- 「バニッシュされない」로 막지 못한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_LIFEBURST)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=5000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{C}") and tc:IsRelateToEffect(e) then Duel.SendToEna(tc) end
  end)
  c:RegisterEffect(e1)
end
