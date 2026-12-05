-- WXDi-P12-063 紅将　リル//ディソナ
-- 【自】：このシグニがアタックしたとき、あなたの場に他の《ディソナアイコン》のシグニがある場合、対戦相手のパワー8000以下のシグニ１体を対象とし、《赤》《無》を支払ってもよい。そうした場合、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetCondition(function(e,tp)
    local h=e:GetHandler()
    return Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() and x:IsSetCard(SET_DISSONA) end,tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) then return end
    if Duel.PayEna(tp,"{R}{C}") then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
end
