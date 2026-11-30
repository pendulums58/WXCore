-- WXDi-P00-052 紅魔　ヘラ
-- 【自】：このシグニがアタックしたとき、あなたの場にあるすべてのシグニが赤の場合、対戦相手のパワー５０００以下のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  -- 赤青 시그니도 赤이다(FAQ 1)
  e1:SetCondition(function(e,tp)
    return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not x:IsColor(COLOR_RED) end,tp,LOCATION_SZONE,0,nil):GetCount()==0
  end)
  e1:SetTarget(aux.BanishPowerTarget(5000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
